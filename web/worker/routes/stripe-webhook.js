import { verifyWebhook,StripeClient } from '../stripe.js';
import { ensureStripeDb } from '../stripe-db.js';
import { fulfillSession,fulfillInvoice,syncSubscription,invoiceSubscription,handleRisk } from '../stripe-billing.js';

export async function stripeWebhook(request,env) {
  const body=new Uint8Array(await request.arrayBuffer());
  const event=await verifyWebhook(env,body,request.headers.get('stripe-signature'));
  if (!event) return new Response('bad signature',{status:401});
  if (typeof event.livemode !== 'boolean' || event.livemode !== env.STRIPE_SECRET_KEY.includes('_live_')) return new Response('wrong mode',{status:400});
  await ensureStripeDb(env);
  const stripe=new StripeClient(env), obj=event.data.object;
  switch(event.type) {
    case 'checkout.session.completed':
    case 'checkout.session.async_payment_succeeded':
      await fulfillSession(env,stripe,obj.id,event.created); break;
    case 'invoice.paid':
      await fulfillInvoice(env,stripe,obj.id,event.created); break;
    case 'invoice.payment_failed':
      await syncSubscription(env,stripe,invoiceSubscription(await stripe.get('/invoices/'+encodeURIComponent(obj.id))),event.created); break;
    case 'customer.subscription.created':
    case 'customer.subscription.updated':
    case 'customer.subscription.deleted':
      await syncSubscription(env,stripe,obj.id,event.created); break;
    case 'charge.dispute.created':
    case 'charge.refunded':
    case 'radar.early_fraud_warning.created':
      await handleRisk(env,stripe,event); break;
    case 'checkout.session.async_payment_failed':
      console.warn('Stripe delayed payment failed',event.id); break;
  }
  return new Response('ok');
}
