import { verifyWebhook } from '../stripe.js';
import { findByOrder } from '../db.js';
import { applyPayment } from '../pro.js';

// POST /api/stripe/webhook
// Stripe tells us a Checkout Session was paid.
export async function stripeWebhook(request, env) {
  const body = new Uint8Array(await request.arrayBuffer());
  const event = await verifyWebhook(env, body, request.headers.get('stripe-signature'));
  if (!event) return new Response('bad signature', { status: 401 });

  if (event.type === 'checkout.session.completed') {
    const session = event.data.object;
    const orderId = session.metadata?.order_id;
    if (orderId) {
      const sub = await findByOrder(env, orderId);
      if (sub && session.payment_status === 'paid') {
        // Reuse the same Pro activation logic as CHIP.
        await applyPayment(env, sub, {
          id: session.id,
          status: 'paid',
          purchase: { total: session.amount_total },
        });
      }
    }
  }
  return new Response('ok');
}