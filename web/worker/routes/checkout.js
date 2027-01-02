import { PLANS } from '../plans.js';
import { createPurchase } from '../chip.js';
import { insertOrder, update, upgradeDb } from '../db.js';
import { json, readJson, randomId } from '../http.js';

// POST /api/checkout {plan, email} -> {url} of CHIP's payment page.
export async function checkout(request, env) {
  const { plan, email } = await readJson(request);
  if (!Object.hasOwn(PLANS, plan)) return json({ error: 'Pick monthly, yearly or lifetime.' }, 400);
  if (typeof email !== 'string' || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 200) {
    return json({ error: 'Please type a valid email.' }, 400);
  }
  const order = { order_id: randomId(12), pro_key: randomId(24), email: email.trim().toLowerCase(), plan };
  await insertOrder(env, order);
  // Back to the address the buyer is on: their Pro key and their work are
  // kept in that address's own browser storage.
  const site = new URL(request.url).origin;
  const purchase = await createPurchase(env, {
    email: order.email,
    product: PLANS[plan].name,
    price: PLANS[plan].price,
    reference: order.order_id,
    saveCard: !PLANS[plan].lifetime, // lifetime is paid once, no card kept
    redirects: {
      success: `${site}/?paid=${order.order_id}`,
      failure: `${site}/?payment=failed`,
      cancel: `${site}/?payment=cancelled`,
    },
    callback: `${site}/api/chip/callback`,
  });
  // Kept so the buyer still gets Pro if CHIP's callback never arrives.
  await upgradeDb(env);
  await update(env, order.order_id, { first_purchase: purchase.id }).catch(() => {});
  return json({ url: purchase.checkout_url });
}
