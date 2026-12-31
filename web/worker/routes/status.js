import { findByKey, update } from '../db.js';
import { deleteSavedCard } from '../chip.js';
import { publicView } from '../pro.js';
import { json, readJson } from '../http.js';

// POST /api/status {key}: is this Pro key active, and until when.
export async function status(request, env) {
  const { key } = await readJson(request);
  const sub = typeof key === 'string' && key.length > 20 ? await findByKey(env, key) : null;
  if (!sub) return json({ error: 'That Pro key was not found.' }, 404);
  return json(publicView(sub));
}

// POST /api/cancel {key}: stops renewals. Pro stays until the paid time ends.
export async function cancel(request, env) {
  const { key } = await readJson(request);
  const sub = typeof key === 'string' && key.length > 20 ? await findByKey(env, key) : null;
  if (!sub) return json({ error: 'That Pro key was not found.' }, 404);
  if (sub.token_id && sub.client_id) {
    try {
      await deleteSavedCard(env, sub.client_id, sub.token_id);
    } catch {} // the cancel flag below still stops all renewals
  }
  await update(env, sub.order_id, { cancelled: 1 });
  return json(publicView({ ...sub, cancelled: 1 }));
}
