import { PLANS, DAY, FOREVER } from './plans.js';

// The rules for turning a one-time payment into Pro time.

export const isPro = (sub, now = Date.now()) =>
  !!sub && ['active', 'past_due'].includes(sub.status) && (sub.paid_until ?? 0) > now;

/**
 * Adds one plan period to [sub] for a paid [purchase]. Safe to call twice
 * for the same purchase (Stripe may send the same message again).
 */
export async function applyPayment(env, sub, purchase) {
  if (purchase.status !== 'paid') return false;
  const amount = purchase.purchase?.total ?? 0;
  const plan = PLANS[sub.plan];
  const now = Date.now();
  // Both steps happen together or not at all, and only once per payment.
  const [changed] = await env.DB.batch([
    env.DB.prepare(`UPDATE subs SET status='active',
      paid_until=CASE WHEN ?=1 THEN ? ELSE MAX(?,COALESCE(paid_until,0))+? END
      WHERE order_id=? AND NOT EXISTS (SELECT 1 FROM payments WHERE purchase_id=?)`)
      .bind(plan.lifetime ? 1 : 0, FOREVER, now, (plan.days ?? 0) * DAY, sub.order_id, purchase.id),
    env.DB.prepare('INSERT OR IGNORE INTO payments (purchase_id,order_id,amount,paid_at) VALUES (?,?,?,?)')
      .bind(purchase.id, sub.order_id, amount, now),
  ]);
  return changed.meta.changes > 0;
}

/** What the browser is told about a subscription (never the card or email). */
export function publicView(sub, stripe = null) {
  return {
    pro: isPro(sub),
    plan: sub?.plan ?? null,
    stripeSubscription: !!stripe?.subscription_id,
    paidUntil: sub?.paid_until ?? null,
    lifetime: !!PLANS[sub?.plan]?.lifetime,
    renews: !!sub && !PLANS[sub.plan]?.lifetime && !sub.cancelled && !!stripe?.subscription_id,
  };
}
