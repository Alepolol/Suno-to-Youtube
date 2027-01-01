// Small helpers around the D1 database (see schema.sql).

// Columns added after the first launch. Added to the live database the
// first time they're needed, so nobody has to run anything by hand.
let upgraded = null;
export function upgradeDb(env) {
  upgraded ??= env.DB.prepare('ALTER TABLE subs ADD COLUMN first_purchase TEXT').run().catch(() => {}); // already there
  return upgraded;
}

export const findByOrder = (env, id) =>
  env.DB.prepare('SELECT * FROM subs WHERE order_id = ?').bind(id).first();

export const findByKey = (env, key) =>
  env.DB.prepare('SELECT * FROM subs WHERE pro_key = ?').bind(key).first();

export function insertOrder(env, row) {
  return env.DB.prepare(
    'INSERT INTO subs (order_id, pro_key, email, plan, status, created_at) VALUES (?, ?, ?, ?, ?, ?)',
  ).bind(row.order_id, row.pro_key, row.email, row.plan, 'created', Date.now()).run();
}

/** Records a payment once. Returns false if it was already counted. */
export async function recordPayment(env, purchaseId, orderId, amount) {
  const r = await env.DB.prepare(
    'INSERT OR IGNORE INTO payments (purchase_id, order_id, amount, paid_at) VALUES (?, ?, ?, ?)',
  ).bind(purchaseId, orderId, amount, Date.now()).run();
  return r.meta.changes > 0;
}

export function update(env, orderId, fields) {
  const keys = Object.keys(fields);
  const sql = `UPDATE subs SET ${keys.map((k) => `${k} = ?`).join(', ')} WHERE order_id = ?`;
  return env.DB.prepare(sql).bind(...keys.map((k) => fields[k]), orderId).run();
}

/** Subscriptions whose paid time ends before [before] and can renew. */
export async function dueForRenewal(env, before) {
  const r = await env.DB.prepare(
    `SELECT * FROM subs WHERE status IN ('active', 'past_due') AND cancelled = 0
     AND token_id IS NOT NULL AND paid_until < ? LIMIT 50`,
  ).bind(before).all();
  return r.results;
}
