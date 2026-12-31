import { isFromChip } from '../signature.js';
import { findByOrder } from '../db.js';
import { applyPayment } from '../pro.js';

// POST /api/chip/callback: CHIP tells us a purchase was paid.
// Only trusted if CHIP's signature checks out. Always answers 200 for
// purchases we don't know, so CHIP stops retrying them.
export async function callback(request, env) {
  const body = new Uint8Array(await request.arrayBuffer());
  if (!(await isFromChip(env, body, request.headers.get('X-Signature')))) {
    return new Response('bad signature', { status: 401 });
  }
  const purchase = JSON.parse(new TextDecoder().decode(body));
  const sub = purchase.reference ? await findByOrder(env, purchase.reference) : null;
  if (sub) await applyPayment(env, sub, purchase);
  return new Response('ok');
}
