import { verifyWebhook } from '../stripe.js';
import { findByOrder } from '../db.js';
import { stripePaid } from '../stripe-paid.js';

// POST /api/stripe/webhook
// Stripe tells us a Checkout Session was paid. Only trusted if Stripe's
// signature checks out (see verifyWebhook).
export async function stripeWebhook(request, env) {
  const body = new Uint8Array(await request.arrayBuffer());
  const event = await verifyWebhook(env, body, request.headers.get('stripe-signature'));
  if (!event) return new Response('bad signature', { status: 401 });

  // Card payments finish at once; some bank payments finish a little later.
  if (event.type === 'checkout.session.completed' || event.type === 'checkout.session.async_payment_succeeded') {
    const session = event.data.object;
    const sub = session.metadata?.order_id ? await findByOrder(env, session.metadata.order_id) : null;
    if (sub) await stripePaid(env, sub, session);
  }
  return new Response('ok');
}