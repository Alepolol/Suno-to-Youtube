import { PLANS, DAY } from './plans.js';


// The rules for turning a paid CHIP purchase into Pro time.

export const isPro = (sub, now = Date.now()) =>
  !!sub && ['active', 'past_due'].includes(sub.status) && (sub.paid_until ?? 0) > now;

/**
 * Adds one plan period to [sub] for a paid [purchase]. Safe to call twice
 * for the same purchase (CHIP may send the same callback again).
 */
export async function applyPayment(env, sub, purchase) {
  if (purchase.status !== 'paid') return false;
  const amount = purchase.purchase?.total ?? 0;
  const dayMs=PLANS[sub.plan].days*DAY;
  const now=Date.now();
  const [changed] = await env.DB.batch([
    env.DB.prepare(`UPDATE subs SET status='active',paid_until=MAX(?,COALESCE(paid_until,0))+?,
      token_id=COALESCE(?,token_id),client_id=COALESCE(?,client_id)
      WHERE order_id=? AND NOT EXISTS (SELECT 1 FROM payments WHERE purchase_id=?)`)
      .bind(now,dayMs,purchase.is_recurring_token?purchase.id:null,purchase.client_id??null,sub.order_id,purchase.id),
    env.DB.prepare('INSERT OR IGNORE INTO payments (purchase_id,order_id,amount,paid_at) VALUES (?,?,?,?)')
      .bind(purchase.id,sub.order_id,amount,now),
  ]);
  return changed.meta.changes>0;
}

/** What the browser is told about a subscription (never the card or email). */
export function publicView(sub, stripe = null) {
  return {
    pro: isPro(sub),
    plan: sub?.plan ?? null,
    stripeSubscription: !!stripe?.subscription_id,
    paidUntil: sub?.paid_until ?? null,
    renews: !!sub && !sub.cancelled && (stripe ? !!stripe.subscription_id && !stripe.risk_hold : !!sub.token_id),
  };
}
