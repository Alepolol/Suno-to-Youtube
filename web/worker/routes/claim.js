import { findByOrder, update } from '../db.js';
import { isPro, publicView, applyPayment } from '../pro.js';
import { getPurchase } from '../chip.js';
import { getCheckoutSession } from '../stripe.js';
import { stripePaid } from '../stripe-paid.js';
import { json, readJson } from '../http.js';

// POST /api/claim {order}: after paying, the browser swaps its order id for
// the Pro key, once. CHIP's callback can arrive a few seconds after the
// buyer comes back, so "waiting" just means try again shortly.
export async function claim(request, env) {
  const { order } = await readJson(request);
  let sub = typeof order === 'string' ? await findByOrder(env, order) : null;
  if (!sub) return json({ error: 'Order not found.' }, 404);
  if (!isPro(sub) && sub.first_purchase) {
    // No webhook yet: ask the payment company directly whether it was paid.
    // This comes straight from them with our secret key, so it can be trusted.
    try {
      if (sub.first_purchase.startsWith('cs_')) {
        // Stripe checkout (cs_...): ask Stripe whether this session was paid.
        const session = await getCheckoutSession(env, sub.first_purchase);
        if (await stripePaid(env, sub, session)) sub = await findByOrder(env, order);
      } else {
        const purchase = await getPurchase(env, sub.first_purchase);
        if (purchase.reference === sub.order_id && (await applyPayment(env, sub, purchase))) sub = await findByOrder(env, order);
      }
    } catch {} // Stripe or CHIP unreachable: the browser asks again shortly
  }
  if (!isPro(sub)) return json({ waiting: true });
  if (sub.claimed) return json({ error: 'This Pro key was already given out. Use the key you saved, or contact us.' }, 409);
  await update(env, sub.order_id, { claimed: 1 });
  return json({ key: sub.pro_key, ...publicView(sub) });
}
