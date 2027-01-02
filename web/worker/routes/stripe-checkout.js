import { PLANS } from '../plans.js';
import { createCheckoutSession } from '../stripe.js';
import { insertOrder, update, upgradeDb } from '../db.js';
import { json, readJson, randomId } from '../http.js';

export async function stripeCheckout(request, env) {
  try {
    const body = await readJson(request);
    const plan = body.plan;
    const email = body.email;

    if (!Object.hasOwn(PLANS, plan)) return json({ error: 'Pick monthly, yearly or lifetime.' }, 400);
    if (typeof email !== 'string' || !email.includes('@') || email.length < 5 || email.length > 200) {
      return json({ error: 'Please type a valid email.' }, 400);
    }
    if (!env.STRIPE_SECRET_KEY) return json({ error: 'Stripe is not set up yet.' }, 503);

    const order = {
      order_id: randomId(12),
      pro_key: randomId(24),
      email: email.trim().toLowerCase(),
      plan: plan
    };
    await insertOrder(env, order);

    // Back to the address the buyer is on: their Pro key and their work are
    // kept in that address's own browser storage.
    const site = new URL(request.url).origin;
    const successUrl = site + '/?paid=' + order.order_id;
    const cancelUrl = site + '/?payment=cancelled';

    const session = await createCheckoutSession(env, {
      email: order.email,
      plan: plan,
      price: PLANS[plan].price,
      name: PLANS[plan].name,
      orderId: order.order_id,
      successUrl: successUrl,
      cancelUrl: cancelUrl
    });

    await upgradeDb(env);
    await update(env, order.order_id, { first_purchase: session.id }).catch(() => {});
    return json({ url: session.url });
  } catch (e) {
    return json({ error: 'Stripe error: ' + (e.message || String(e)) }, 500);
  }
}