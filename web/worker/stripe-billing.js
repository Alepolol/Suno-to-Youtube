import { StripeClient,idOf } from './stripe.js';
import { PLANS } from './plans.js';
import { findByOrder,update } from './db.js';
import { applyPayment } from './pro.js';
import { stripeByOrder,stripeBySubscription,bindSession,bindSubscription,recordStripeInvoice,setStripeRisk,recordReview } from './stripe-db.js';

export const invoiceSubscription = invoice => idOf(invoice.parent?.subscription_details?.subscription || invoice.subscription);
const get = (client,type,id) => client.get('/'+type+'/'+encodeURIComponent(id));
async function subscriptionOrder(env, stripe, id) {
  if (!id) return null;
  const sub = await get(stripe,'subscriptions',id);
  let mapping = await stripeBySubscription(env,id);
  if (!mapping && sub.metadata?.order_id) {
    mapping = await stripeByOrder(env,sub.metadata.order_id);
    if (mapping) {
      await bindSubscription(env,mapping.order_id,id);
      mapping = await stripeByOrder(env,mapping.order_id);
    }
  }
  if (!mapping) return null; // unrelated Stripe product
  const row = await findByOrder(env,mapping.order_id);
  const plan = PLANS[row?.plan];
  const item = sub.items?.data?.[0];
  if (!row || !plan || sub.metadata?.order_id !== row.order_id || sub.metadata?.plan !== row.plan ||
      sub.items?.data?.length !== 1 || item.quantity !== 1 ||
      item.price?.currency !== 'myr' || !(item.price?.unit_amount > 0) || // not compared with today's price: old buyers keep theirs
      item.price?.recurring?.interval !== 'day' || item.price?.recurring?.interval_count !== plan.days) {
    throw new Error('Unexpected Stripe subscription plan');
  }
  return {sub,mapping,row,item,plan};
}
export async function syncSubscription(env,stripe,id,eventAt=0) {
  const ctx = await subscriptionOrder(env,stripe,id);
  if (!ctx) return null;
  const {sub,mapping,row}=ctx;
  const cancelled = sub.cancel_at_period_end || ['canceled','incomplete_expired','unpaid'].includes(sub.status);
  // Ignore older deliveries; never grant paid time based on subscription status alone.
  await env.DB.batch([
    env.DB.prepare(`UPDATE subs SET cancelled=?, status=CASE
      WHEN status='ended' THEN status WHEN ?='past_due' THEN 'past_due'
      WHEN ?='unpaid' THEN 'past_due' ELSE status END
      WHERE order_id=? AND EXISTS (SELECT 1 FROM stripe_orders WHERE order_id=? AND last_event_at<=?)`)
      .bind(cancelled?1:0,sub.status,sub.status,row.order_id,row.order_id,eventAt),
    env.DB.prepare('UPDATE stripe_orders SET last_event_at=MAX(last_event_at,?) WHERE order_id=?').bind(eventAt,mapping.order_id),
  ]);
  return ctx;
}
export async function fulfillInvoice(env,stripe,invoiceId,eventAt=0) {
  const invoice = await get(stripe,'invoices',invoiceId);
  if (invoice.status !== 'paid') return;
  const ctx = await syncSubscription(env,stripe,invoiceSubscription(invoice),eventAt);
  if (!ctx) return;
  const {row,item}=ctx;
  const price=item.price.unit_amount; // what this buyer signed up for
  const lines = invoice.lines?.data || [];
  const line = lines.find(l => idOf(l.parent?.subscription_item_details?.subscription_item || l.subscription_item) === item.id && !l.parent?.subscription_item_details?.proration);
  if (!line || invoice.currency !== 'myr' || invoice.amount_paid < price || line.amount !== price ||
      !Number.isSafeInteger(line.period?.end)) throw new Error('Unexpected paid invoice amount or period');
  await recordStripeInvoice(env,row.order_id,invoice.id,invoice.amount_paid,line.period.end*1000);
}
export async function fulfillSession(env,stripe,sessionId,eventAt=0) {
  const session = await get(stripe,'checkout/sessions',sessionId);
  const orderId = session.metadata?.order_id;
  if (!orderId) return;
  const row = await findByOrder(env,orderId);
  if (!row || session.metadata?.plan !== row.plan || session.currency !== 'myr' || !(session.amount_total > 0)) throw new Error('Unexpected Stripe Checkout');
  const mapping = await stripeByOrder(env,orderId);
  if (mapping) {
    if (session.mode !== 'subscription' || session.client_reference_id !== orderId) throw new Error('Unexpected subscription checkout');
    await bindSession(env,orderId,session.id);
    const subscriptionId = idOf(session.subscription);
    if (!subscriptionId || session.payment_status !== 'paid') return;
    const ctx = await syncSubscription(env,stripe,subscriptionId,eventAt);
    if (!ctx || ctx.row.order_id !== orderId) throw new Error('Subscription ownership mismatch');
    if (ctx.sub.latest_invoice) await fulfillInvoice(env,stripe,idOf(ctx.sub.latest_invoice),eventAt);
  } else {
    // Previously created Stripe one-time orders retain exactly the purchased period.
    if (session.mode !== 'payment' || row.first_purchase !== session.id || session.payment_status !== 'paid') return;
    await applyPayment(env,row,{id:session.id,status:'paid',purchase:{total:session.amount_total}});
  }
}
export async function recoverStripe(env,row,mapping) {
  const stripe = new StripeClient(env);
  if (mapping?.subscription_id) {
    const ctx=await syncSubscription(env,stripe,mapping.subscription_id,Math.floor(Date.now()/1000));
    if (ctx?.sub.latest_invoice) await fulfillInvoice(env,stripe,idOf(ctx.sub.latest_invoice),Math.floor(Date.now()/1000));
  } else if (mapping?.session_id) await fulfillSession(env,stripe,mapping.session_id,Math.floor(Date.now()/1000));
  else if (row.first_purchase?.startsWith('cs_')) await fulfillSession(env,stripe,row.first_purchase);
}
// Resolve risk events through Charge -> PaymentIntent -> InvoicePayment -> Invoice -> Subscription.
// Full refunds and disputes suspend access pending manual review; partial refunds and warnings are logged.
export async function handleRisk(env,stripe,event) {
  const obj=event.data.object;
  const chargeId=event.type==='charge.refunded'?obj.id:idOf(obj.charge);
  if (!chargeId) return;
  const charge=await get(stripe,'charges',chargeId);
  const pid=idOf(charge.payment_intent);
  if (!pid) return;
  const suspend=event.type==='charge.dispute.created'||(event.type==='charge.refunded'&&charge.refunded);
  const payments=await stripe.get('/invoice_payments',{'payment[type]':'payment_intent','payment[payment_intent]':pid,limit:'100'});
  for (const p of payments.data||[]) {
    const inv=await get(stripe,'invoices',idOf(p.invoice));
    const ctx=await subscriptionOrder(env,stripe,invoiceSubscription(inv));
    if (ctx) {
      await recordReview(env,event,ctx.row.order_id);
      if (suspend) await setStripeRisk(env,ctx.row.order_id);
      console.warn('Stripe billing review required', event.type,event.id);
    }
  }
  if (!(payments.data||[]).length) {
    const sessions=await stripe.get('/checkout/sessions',{payment_intent:pid,limit:'100'});
    for (const session of sessions.data||[]) {
      const row=await findByOrder(env,session.metadata?.order_id||'');
      if (row?.first_purchase===session.id) {
        await recordReview(env,event,row.order_id);
        if (suspend) await env.DB.batch([
          env.DB.prepare("UPDATE subs SET status='ended' WHERE order_id=?").bind(row.order_id),
          env.DB.prepare('INSERT OR IGNORE INTO payments(purchase_id,order_id,amount,paid_at) VALUES (?,?,?,?)').bind(session.id,row.order_id,session.amount_total||0,Date.now()),
        ]);
      }
    }
  }
}
