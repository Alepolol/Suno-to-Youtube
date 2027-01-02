import { applyPayment } from './pro.js';

// Turns a paid Stripe Checkout Session into Pro time for its order.
// Used by the webhook and by the check when the buyer comes back, with the
// session id as the payment id, so paying once only ever counts once.
export function stripePaid(env, sub, session) {
  if (!session || session.payment_status !== 'paid') return false;
  if (session.metadata?.order_id !== sub.order_id) return false;
  return applyPayment(env, sub, { id: session.id, status: 'paid', purchase: { total: session.amount_total } });
}
