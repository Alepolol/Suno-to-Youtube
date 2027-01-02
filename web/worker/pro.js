import { PLANS, DAY, FOREVER } from './plans.js';
import { recordPayment, update } from './db.js';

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
  const fresh = await recordPayment(env, purchase.id, sub.order_id, amount);
  if (!fresh) return false;
  const plan = PLANS[sub.plan];
  const start = Math.max(Date.now(), sub.paid_until ?? 0);
  const fields = { status: 'active', paid_until: plan.lifetime ? FOREVER : start + plan.days * DAY };
  // The first payment saves the card (if the buyer used a card). Lifetime
  // never renews, so it never keeps a card.
  if (purchase.is_recurring_token && !plan.lifetime) fields.token_id = purchase.id;
  if (purchase.client_id) fields.client_id = purchase.client_id;
  await update(env, sub.order_id, fields);
  return true;
}

/** What the browser is told about a subscription (never the card or email). */
export function publicView(sub) {
  return {
    pro: isPro(sub),
    plan: sub?.plan ?? null,
    paidUntil: sub?.paid_until ?? null,
    lifetime: !!PLANS[sub?.plan]?.lifetime,
    renews: !!sub && !PLANS[sub.plan]?.lifetime && !sub.cancelled && !!sub.token_id,
  };
}
