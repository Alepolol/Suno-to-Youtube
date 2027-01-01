import test from 'node:test';
import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { verifyWebhook,createCheckoutSession } from '../worker/stripe.js';
import { ensureStripeDb,createStripeOrder,bindSession,bindSubscription,recordStripeInvoice,setStripeRisk,stripeByOrder } from '../worker/stripe-db.js';
import { findByOrder } from '../worker/db.js';
import { applyPayment,publicView } from '../worker/pro.js';
import { claim } from '../worker/routes/claim.js';
import { stripeWebhook } from '../worker/routes/stripe-webhook.js';
const mockDB = () => {
  const db=new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../worker/schema.sql',import.meta.url),'utf8'));
  const wrap=(sql,args=[])=>({
    bind:(...v)=>wrap(sql,v), first:async()=>db.prepare(sql).get(...args),
    exec:()=>({meta:{changes:Number(db.prepare(sql).run(...args).changes)}}),
    run:async()=>wrap(sql,args).exec()
  });
  return {prepare:sql=>wrap(sql),batch:async xs=>{
    db.exec('BEGIN');try{const r=xs.map(x=>x.exec());db.exec('COMMIT');return r;}catch(e){db.exec('ROLLBACK');throw e;}
  }};
};
test('signature checks HMAC, timestamp, raw body and missing secret',async()=>{
  const t=Math.floor(Date.now()/1000), secret='local-only-secret', body=Buffer.from(JSON.stringify({type:'test'}));
  const sig=createHmac('sha256',secret).update(String(t)+'.').update(body).digest('hex');
  const env={STRIPE_WEBHOOK_SECRET:secret}, header='t='+t+',v1='+sig;
  assert.equal((await verifyWebhook(env,body,header)).type,'test');
  assert.equal(await verifyWebhook(env,Buffer.from('{}'),header),null);
  assert.equal(await verifyWebhook(env,body,header,(t+301)*1000),null);
  assert.equal(await verifyWebhook(env,body,'invalid'),null);
  assert.equal(await verifyWebhook({},body,header),null);
});
test('invalid signed webhook is rejected before accessing DB or Stripe',async()=>{
  const res=await stripeWebhook(new Request('https://example.invalid/api/stripe/webhook',{method:'POST',headers:{'stripe-signature':'invalid'},body:'{}'}),{STRIPE_WEBHOOK_SECRET:'local-only'});
  assert.equal(res.status,401);
});
test('checkout requests exact recurring periods and a stable idempotency key',async()=>{
  const old=globalThis.fetch;let params,headers;
  globalThis.fetch=async(_,o)=>{params=new URLSearchParams(o.body);headers=o.headers;return Response.json({id:'cs_test_fake'});};
  try {
    for(const [plan,price,days] of [['monthly',549,31],['yearly',5399,366]]) {
      await createCheckoutSession({STRIPE_SECRET_KEY:'local-only'},{email:'test@example.invalid',plan,price,days,orderId:'order',successUrl:'https://example.invalid',cancelUrl:'https://example.invalid'});
      assert.equal(params.get('mode'),'subscription');
      assert.equal(params.get('line_items[0][price_data][recurring][interval_count]'),String(days));
      assert.equal(params.get('line_items[0][price_data][unit_amount]'),String(price));
      assert.equal(headers['Idempotency-Key'],'optirender-checkout-order');
      assert.equal(params.has('payment_method_types'),false);
    }
  } finally {globalThis.fetch=old;}
});
test('duplicate/out-of-order paid invoices do not extend access and risk hold persists',async()=>{
  const env={DB:mockDB()};
  await ensureStripeDb(env); await ensureStripeDb(env);
  await createStripeOrder(env,{order_id:'o',pro_key:'k',email:'test@example.invalid',plan:'monthly'},'https://example.invalid');
  await bindSession(env,'o','cs_fake'); await bindSubscription(env,'o','sub_fake');
  await assert.rejects(bindSession(env,'o','other'));
  const until=Date.now()+100000;
  await recordStripeInvoice(env,'o','in_one',549,until);
  await recordStripeInvoice(env,'o','in_one',549,until);
  await recordStripeInvoice(env,'o','in_old',549,until-5000);
  assert.equal((await findByOrder(env,'o')).paid_until,until);
  assert.equal(publicView(await findByOrder(env,'o'),await stripeByOrder(env,'o')).renews,true);
  await setStripeRisk(env,'o');
  await recordStripeInvoice(env,'o','in_two',549,until+100000);
  assert.equal(publicView(await findByOrder(env,'o'),await stripeByOrder(env,'o')).pro,false);
});
test('legacy payment extension is atomic and deduplicated',async()=>{
  const env={DB:mockDB()};await env.DB.prepare("INSERT INTO subs(order_id,pro_key,email,plan,status,created_at) VALUES ('legacy','key','e','monthly','created',0)").run();
  const row=await findByOrder(env,'legacy'),payment={id:'chip_one',status:'paid',purchase:{total:549}};
  assert.equal(await applyPayment(env,row,payment),true);
  const until=(await findByOrder(env,'legacy')).paid_until;
  assert.equal(await applyPayment(env,row,payment),false);
  assert.equal((await findByOrder(env,'legacy')).paid_until,until);
});
test('claim retry returns same key only to original claimant',async()=>{
  const env={DB:mockDB()}; await ensureStripeDb(env);
  await createStripeOrder(env,{order_id:'o',pro_key:'k',email:'e',plan:'monthly'},'https://example.invalid');
  await recordStripeInvoice(env,'o','in_one',549,Date.now()+100000);
  const call=nonce=>claim(new Request('https://example.invalid/api/claim',{method:'POST',body:JSON.stringify({order:'o',nonce})}),env);
  const a='11111111-1111-1111-1111-111111111111', b='22222222-2222-2222-2222-222222222222';
  assert.equal((await (await call(a)).json()).key,'k');
  assert.equal((await (await call(a)).json()).key,'k');
  assert.equal((await call(b)).status,409);
});

test('signed invoice lifecycle, failed payment, cancellation and missed webhook recovery',async()=>{
  const {cancel,status}=await import('../worker/routes/status.js');
  const env={DB:mockDB(),STRIPE_SECRET_KEY:'rk_test_fixture',STRIPE_WEBHOOK_SECRET:'fixture'};
  await ensureStripeDb(env);
  await createStripeOrder(env,{order_id:'order',pro_key:'key-long-enough-for-status',email:'a@example.invalid',plan:'monthly'},'https://optirender.app');
  const t=Math.floor(Date.now()/1000), end=t+31*86400;
  const subscription={id:'sub_fixture',customer:'cus_fixture',status:'active',cancel_at_period_end:false,metadata:{order_id:'order',plan:'monthly'},items:{data:[{id:'si_fixture',quantity:1,price:{currency:'myr',unit_amount:549,recurring:{interval:'day',interval_count:31}}}]},latest_invoice:'in_fixture'};
  const invoice={id:'in_fixture',status:'paid',currency:'myr',amount_paid:549,parent:{subscription_details:{subscription:'sub_fixture'}},lines:{data:[{amount:549,period:{end},parent:{subscription_item_details:{subscription_item:'si_fixture',proration:false}}}]}};
  let invoiceGets=0;
  const old=globalThis.fetch;
  globalThis.fetch=async(url,opts)=>{
    if(url.endsWith('/invoices/in_fixture')) {invoiceGets++;return Response.json(invoice);}
    if(url.endsWith('/subscriptions/sub_fixture')) {
      if(opts.method==='POST'){assert.equal(new URLSearchParams(opts.body).get('cancel_at_period_end'),'true');subscription.cancel_at_period_end=true;}
      return Response.json(subscription);
    }
    throw Error('unexpected mocked API request');
  };
  const event=async(type,obj)=>{
    const body=JSON.stringify({id:'evt_fixture',type,created:t,livemode:false,data:{object:obj}});
    const signature=createHmac('sha256',env.STRIPE_WEBHOOK_SECRET).update(t+'.'+body).digest('hex');
    return stripeWebhook(new Request('https://optirender.app/api/stripe/webhook',{method:'POST',headers:{'stripe-signature':'t='+t+',v1='+signature},body}),env);
  };
  const request=path=>new Request('https://optirender.app'+path,{method:'POST',body:JSON.stringify({key:'key-long-enough-for-status'})});
  try {
    assert.equal((await event('invoice.paid',{id:'in_fixture'})).status,200);
    assert.equal((await findByOrder(env,'order')).paid_until,end*1000);
    await event('invoice.paid',{id:'in_fixture'});
    assert.equal((await findByOrder(env,'order')).paid_until,end*1000);
    subscription.status='past_due';invoice.status='open';
    await event('invoice.payment_failed',{id:'in_fixture'});
    assert.equal((await findByOrder(env,'order')).status,'past_due');
    assert.equal((await (await cancel(request('/api/cancel'),env)).json()).renews,false);
    assert.equal(subscription.cancel_at_period_end,true);
    assert.equal((await findByOrder(env,'order')).paid_until,end*1000);
    // Simulate a later paid invoice and missed delivery: expired local entitlement recovers.
    await env.DB.prepare("UPDATE subs SET paid_until=0 WHERE order_id='order'").run();
    invoice.status='paid';subscription.status='active';
    assert.equal((await (await status(request('/api/status'),env)).json()).pro,true);
    assert.ok(invoiceGets>=4);
  } finally {globalThis.fetch=old;}
});
