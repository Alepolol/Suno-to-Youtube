import { findByOrder, update } from '../db.js';
import { isPro, publicView } from '../pro.js';
import { json, readJson } from '../http.js';

// POST /api/claim {order}: after paying, the browser swaps its order id for
// the Pro key, once. CHIP's callback can arrive a few seconds after the
// buyer comes back, so "waiting" just means try again shortly.
export async function claim(request, env) {
  const { order } = await readJson(request);
  const sub = typeof order === 'string' ? await findByOrder(env, order) : null;
  if (!sub) return json({ error: 'Order not found.' }, 404);
  if (!isPro(sub)) return json({ waiting: true });
  if (sub.claimed) return json({ error: 'This Pro key was already given out. Use the key you saved, or contact us.' }, 409);
  await update(env, sub.order_id, { claimed: 1 });
  return json({ key: sub.pro_key, ...publicView(sub) });
}
