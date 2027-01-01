import { PLANS } from '../plans.js';
import { createCheckoutSession } from '../stripe.js';
import { insertOrder, update, upgradeDb } from '../db.js';
import { json, readJson, randomId } from '../http.js';

export async function stripeCheckout(request, env) {
  try {
    const { plan, email } = await readJson(request);
    if (!PLANS[plan]) return json({ error: 'Pick monthly or yearly.' }, 400);
    if (typeof email !== 'string' || !email.includes('@') || email.length < 5 || email.length > 200) {
      return json({ error: 'Please type a valid email.' }, 400);
    }
    if (!env.STRIPE_SECRET_KEY) return json({ error: 'Stripe is not set up yet.' }, 503);

    const order = { order_id: randomId(12), pro_key: randomId(24), email: email.trim().toLowerCase(), plan };
    await insertOrder(env, order);

    const site = env.SITE_URL || new URL(request.url).origin;
    const session = await createCheckoutSession(env, {
      email: order.email,
      plan,
      price: PLANS[plan].price,
      orderId: order.order_id,
      successUrl: `\( {site}/?paid= \){order.order_id}`,
      cancelUrl: `${site}/?payment=cancelled`,
    });

    await upgradeDb(env);
    await update(env, order.order_id, { first_purchase: session.id }).catch(() => {});
    return json({ url: session.url });
  } catch (e) {
    return json({ error: 'Stripe error: ' + (e.message || String(e)) }, 500);
  }
}