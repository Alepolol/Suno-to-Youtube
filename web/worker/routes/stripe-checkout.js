import { PLANS } from '../plans.js';
import { createCheckoutSession, StripeClient } from '../stripe.js';
import { findByOrder, insertOrderOnce, update, upgradeDb } from '../db.js';
import { ensureStripeDb, stripeByOrder, createStripeOrder, bindSession } from '../stripe-db.js';
import { json, readJson, randomId } from '../http.js';

// The addresses the shop may run on. Buyers return to the one they are on,
// because their Pro key and work are kept in that address's own storage.
const OURS = /^https:\/\/((www\.)?optirender\.app|([a-z0-9]+-)?suno-to-youtube\.alif-060\.workers\.dev)$/;
const LOCAL = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

// POST /api/stripe/checkout {plan, email, requestId} -> {url} of Stripe's page.
// Monthly and yearly become card subscriptions; lifetime is one payment.
// The browser keeps requestId, so a retry never makes a second order.
export async function stripeCheckout(request, env) {
  const { plan, email: rawEmail, requestId } = await readJson(request);
  if (!Object.hasOwn(PLANS, plan)) return json({ error: 'Pick monthly, yearly or lifetime.' }, 400);
  if (typeof rawEmail !== 'string' || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail.trim()) || rawEmail.length > 200) {
    return json({ error: 'Please type a valid email.' }, 400);
  }
  if (!env.STRIPE_SECRET_KEY || !env.STRIPE_WEBHOOK_SECRET) return json({ error: 'Payment is temporarily unavailable.' }, 503);
  if (typeof requestId !== 'string' || !/^[a-f0-9-]{36}$/.test(requestId)) {
    return json({ error: 'Please reload the page, then try again.' }, 400);
  }
  const origin = new URL(request.url).origin;
  const testing = LOCAL.test(origin) && env.STRIPE_SECRET_KEY.includes('_test_');
  if (!OURS.test(origin) && !testing) return json({ error: 'Invalid checkout address.' }, 400);

  const email = rawEmail.trim().toLowerCase();
  const { price, days, name, lifetime } = PLANS[plan];
  const orderId = 'stripe-' + requestId;
  const order = { order_id: orderId, pro_key: randomId(24), email, plan };
  await ensureStripeDb(env);
  await upgradeDb(env);
  if (lifetime) await insertOrderOnce(env, order);
  else await createStripeOrder(env, order, origin);

  const row = await findByOrder(env, orderId);
  const mapping = lifetime ? null : await stripeByOrder(env, orderId);
  if (!row || row.email !== email || row.plan !== plan || (!lifetime && mapping?.origin !== origin)) {
    return json({ error: 'Checkout request does not match.' }, 409);
  }
  const started = lifetime ? row.first_purchase : mapping.session_id;
  if (started) {
    const session = await new StripeClient(env).get('/checkout/sessions/' + encodeURIComponent(started));
    if (session.status === 'open' && session.url) return json({ url: session.url });
    if (session.status === 'complete') return json({ url: origin + '/?paid=' + orderId });
    return json({ error: 'That checkout expired. Please tap Get Pro again.', resetCheckout: true }, 409);
  }
  // Stripe remembers a request for 24 hours, so never repeat an older one.
  if (Date.now() - row.created_at > 23 * 60 * 60 * 1000) {
    return json({ error: 'That checkout expired. Please tap Get Pro again.', resetCheckout: true }, 409);
  }
  const session = await createCheckoutSession(env, {
    email, plan, price, days, name, lifetime, orderId,
    successUrl: origin + '/?paid=' + orderId,
    cancelUrl: origin + '/?payment=cancelled',
  });
  if (lifetime) await update(env, orderId, { first_purchase: session.id });
  else await bindSession(env, orderId, session.id);
  return json({ url: session.url });
}
