// Additive, non-destructive migration. D1 batch is transactional.
const statements = [
  `CREATE TABLE IF NOT EXISTS stripe_orders (
    order_id TEXT PRIMARY KEY REFERENCES subs(order_id),
    origin TEXT NOT NULL, session_id TEXT UNIQUE, subscription_id TEXT UNIQUE,
    risk_hold INTEGER NOT NULL DEFAULT 0, last_event_at INTEGER NOT NULL DEFAULT 0
  )`,
  `CREATE TABLE IF NOT EXISTS stripe_review_events (event_id TEXT PRIMARY KEY, order_id TEXT NOT NULL, kind TEXT NOT NULL, created_at INTEGER NOT NULL)`,
  `CREATE TABLE IF NOT EXISTS pro_claims (order_id TEXT PRIMARY KEY REFERENCES subs(order_id), nonce TEXT NOT NULL)`,
];
export async function ensureStripeDb(env) {
  await env.DB.batch(statements.map(sql => env.DB.prepare(sql)));
}
export const stripeByOrder = (env,id) => env.DB.prepare('SELECT * FROM stripe_orders WHERE order_id=?').bind(id).first();
export const stripeBySubscription = (env,id) => env.DB.prepare('SELECT * FROM stripe_orders WHERE subscription_id=?').bind(id).first();
export const stripeBySession = (env,id) => env.DB.prepare('SELECT * FROM stripe_orders WHERE session_id=?').bind(id).first();
export async function createStripeOrder(env, order, origin) {
  await env.DB.batch([
    env.DB.prepare("INSERT OR IGNORE INTO subs (order_id,pro_key,email,plan,status,created_at) VALUES (?,?,?,?, 'created',?)").bind(order.order_id,order.pro_key,order.email,order.plan,Date.now()),
    env.DB.prepare('INSERT OR IGNORE INTO stripe_orders (order_id,origin) VALUES (?,?)').bind(order.order_id,origin),
  ]);
}
export async function bindSession(env, orderId, sessionId) {
  const r = await env.DB.prepare('UPDATE stripe_orders SET session_id=? WHERE order_id=? AND (session_id IS NULL OR session_id=?)').bind(sessionId,orderId,sessionId).run();
  if (!r.meta.changes) throw new Error('Stripe session mismatch');
}
export async function bindSubscription(env, orderId, subscriptionId) {
  const r = await env.DB.prepare('UPDATE stripe_orders SET subscription_id=? WHERE order_id=? AND (subscription_id IS NULL OR subscription_id=?)').bind(subscriptionId,orderId,subscriptionId).run();
  if (!r.meta.changes) throw new Error('Stripe subscription mismatch');
}
// Apply paid invoice AND durable deduplication together; max avoids extending on replay.
export async function recordStripeInvoice(env, orderId, invoiceId, amount, until) {
  await env.DB.batch([
    env.DB.prepare('INSERT OR IGNORE INTO payments (purchase_id,order_id,amount,paid_at) VALUES (?,?,?,?)').bind(invoiceId,orderId,amount,Date.now()),
    env.DB.prepare(`UPDATE subs SET paid_until=MAX(COALESCE(paid_until,0),?), status='active'
      WHERE order_id=? AND EXISTS (SELECT 1 FROM stripe_orders WHERE order_id=? AND risk_hold=0)`).bind(until,orderId,orderId),
  ]);
}
export async function setStripeRisk(env, orderId) {
  await env.DB.batch([
    env.DB.prepare('UPDATE stripe_orders SET risk_hold=1 WHERE order_id=?').bind(orderId),
    env.DB.prepare("UPDATE subs SET status='ended' WHERE order_id=?").bind(orderId),
  ]);
}

export function recordReview(env,event,orderId) {
  return env.DB.prepare('INSERT OR IGNORE INTO stripe_review_events(event_id,order_id,kind,created_at) VALUES (?,?,?,?)').bind(event.id,orderId,event.type,Date.now()).run();
}
