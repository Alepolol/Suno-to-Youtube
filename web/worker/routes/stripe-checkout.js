import { PLANS } from '../plans.js';
import { createCheckoutSession, StripeClient } from '../stripe.js';
import { findByOrder } from '../db.js';
import { ensureStripeDb, stripeByOrder, createStripeOrder, bindSession } from '../stripe-db.js';
import { json, readJson, randomId } from '../http.js';

export async function stripeCheckout(request, env) {
  const {plan,email:rawEmail,requestId} = await readJson(request);
  if (!Object.hasOwn(PLANS,plan)) return json({error:'Pick monthly or yearly.'},400);
  if (typeof rawEmail !== 'string' || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail.trim()) || rawEmail.length > 200) return json({error:'Please type a valid email.'},400);
  if (!env.STRIPE_SECRET_KEY || !env.STRIPE_WEBHOOK_SECRET) return json({error:'Payment is temporarily unavailable.'},503);
  if (typeof requestId !== 'string' || !/^[a-f0-9-]{36}$/.test(requestId)) return json({error:'Reload the page to start checkout.'},400);
  const email = rawEmail.trim().toLowerCase();
  const origin = new URL(request.url).origin;
  // Preserve the browser's origin so saved projects and Pro keys survive Checkout.
  const allowed = ['https://optirender.app','https://www.optirender.app',env.SITE_URL && new URL(env.SITE_URL).origin];
  if (!allowed.includes(origin) && !(/^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin) && env.STRIPE_SECRET_KEY.includes('_test_'))) return json({error:'Invalid checkout origin.'},400);
  await ensureStripeDb(env);
  const orderId = 'stripe-' + requestId;
  await createStripeOrder(env,{order_id:orderId,pro_key:randomId(24),email,plan},origin);
  const row = await findByOrder(env,orderId);
  const mapping = await stripeByOrder(env,orderId);
  if (!row || !mapping || row.email !== email || row.plan !== plan || mapping.origin !== origin) return json({error:'Checkout request does not match.'},409);
  if (mapping.session_id) {
    const session = await new StripeClient(env).get('/checkout/sessions/'+encodeURIComponent(mapping.session_id));
    if (session.status === 'open' && session.url) return json({url:session.url});
    if (session.status === 'complete') return json({url: origin+'/?paid='+orderId});
    return json({error:'Checkout expired. Please start again.',resetCheckout:true},409);
  }
  // Stripe retains idempotency keys for at least 24h, so never recreate an unknown older request.
  if (Date.now()-row.created_at > 23*60*60*1000) return json({error:'Checkout expired. Contact support if charged.',resetCheckout:true},409);
  const session = await createCheckoutSession(env,{email,plan,price:PLANS[plan].price,days:PLANS[plan].days,orderId,
    successUrl:origin+'/?paid='+orderId,cancelUrl:origin+'/?payment=cancelled'});
  await bindSession(env,orderId,session.id);
  return json({url:session.url});
}
