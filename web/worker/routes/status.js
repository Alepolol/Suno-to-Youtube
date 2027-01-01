import { findByKey,update } from '../db.js';
import { deleteSavedCard } from '../chip.js';
import { publicView,isPro } from '../pro.js';
import { json,readJson } from '../http.js';
import { ensureStripeDb,stripeByOrder } from '../stripe-db.js';
import { StripeClient,idOf } from '../stripe.js';
import { recoverStripe } from '../stripe-billing.js';
const keyRow=async (request,env)=>{
  const {key}=await readJson(request);
  return typeof key==='string'&&key.length>20?findByKey(env,key):null;
};
export async function status(request,env) {
  const sub=await keyRow(request,env);
  if (!sub) return json({error:'That Pro key was not found.'},404);
  await ensureStripeDb(env);
  const mapping=await stripeByOrder(env,sub.order_id);
  if (mapping?.subscription_id && !mapping.risk_hold && !isPro(sub)) {
    // If a renewal webhook was missed, verify the latest paid invoice with Stripe.
    try { await recoverStripe(env,sub,mapping); } catch {}
    return json(publicView(await findByKey(env,sub.pro_key),await stripeByOrder(env,sub.order_id)));
  }
  return json(publicView(sub,mapping));
}
export async function cancel(request,env) {
  const sub=await keyRow(request,env);
  if (!sub) return json({error:'That Pro key was not found.'},404);
  await ensureStripeDb(env);
  const mapping=await stripeByOrder(env,sub.order_id);
  if (mapping?.subscription_id) {
    const stripe=new StripeClient(env);
    const current=await stripe.get('/subscriptions/'+encodeURIComponent(mapping.subscription_id));
    if (current.status!=='canceled'&&!current.cancel_at_period_end) {
      const result=await stripe.post('/subscriptions/'+encodeURIComponent(mapping.subscription_id),{cancel_at_period_end:'true'},'optirender-cancel-'+mapping.subscription_id);
      if (!result.cancel_at_period_end) return json({error:'Cancellation not confirmed. Please try again.'},502);
    }
  } else if (sub.token_id&&sub.client_id) {
    try { await deleteSavedCard(env,sub.client_id,sub.token_id); } catch {}
  }
  await update(env,sub.order_id,{cancelled:1});
  return json(publicView({...sub,cancelled:1},mapping));
}
export async function portal(request,env) {
  const sub=await keyRow(request,env);
  if (!sub) return json({error:'That Pro key was not found.'},404);
  await ensureStripeDb(env);
  const mapping=await stripeByOrder(env,sub.order_id);
  if (!mapping?.subscription_id) return json({error:'This purchase does not have a Stripe subscription.'},400);
  const stripe=new StripeClient(env);
  const current=await stripe.get('/subscriptions/'+encodeURIComponent(mapping.subscription_id));
  const session=await stripe.post('/billing_portal/sessions',{customer:idOf(current.customer),return_url:mapping.origin});
  return json({url:session.url});
}
