import { ensureStripeDb, stripeByOrder } from './stripe-db.js';
import { recoverStripe } from './stripe-billing.js';
import { DAY } from './plans.js';

// Runs once a day (cron). Stripe charges the cards, not us. This only asks
// Stripe about subscriptions whose paid time just ended or is about to, in
// case one of its "renewal paid" messages never reached us.
export async function checkRenewals(env, now = Date.now()) {
  await ensureStripeDb(env);
  const due = await env.DB.prepare(
    `SELECT s.* FROM subs s JOIN stripe_orders o ON o.order_id = s.order_id
     WHERE o.subscription_id IS NOT NULL AND o.risk_hold = 0
     AND s.paid_until BETWEEN ? AND ? LIMIT 20`,
  ).bind(now - 14 * DAY, now + DAY / 2).all();
  for (const sub of due.results) {
    try {
      await recoverStripe(env, sub, await stripeByOrder(env, sub.order_id));
    } catch (e) {
      console.error('renewal check', e.message); // tried again tomorrow
    }
  }
}
