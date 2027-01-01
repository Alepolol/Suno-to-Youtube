// Stripe Checkout + webhook for the web Pro flow (sandbox first).
// Existing CHIP and Google Play paths are untouched.

const STRIPE_API = 'https://api.stripe.com/v1';

async function stripeCall(env, method, path, body) {
  const res = await fetch(`\( {STRIPE_API} \){path}`, {
    method,
    headers: {
      Authorization: `Bearer ${env.STRIPE_SECRET_KEY}`,
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: body ? new URLSearchParams(body).toString() : undefined,
  });
  const data = await res.json().catch(() => null);
  if (!res.ok) {
    const err = new Error(`Stripe ${method} \( {path} failed ( \){res.status})`);
    err.data = data;
    throw err;
  }
  return data;
}

/** Creates a Stripe Checkout Session (test mode) and returns the session. */
export function createCheckoutSession(env, { email, plan, price, orderId, successUrl, cancelUrl }) {
  return stripeCall(env, 'POST', '/checkout/sessions', {
    mode: 'payment',
    'customer_email': email,
    'line_items[0][price_data][currency]': 'myr',
    'line_items[0][price_data][product_data][name]': plan === 'yearly' ? 'OptiRender Pro (yearly)' : 'OptiRender Pro (monthly)',
    'line_items[0][price_data][unit_amount]': String(price),
    'line_items[0][quantity]': '1',
    'metadata[order_id]': orderId,
    'metadata[plan]': plan,
    success_url: successUrl,
    cancel_url: cancelUrl,
  });
}

/** Verifies a Stripe webhook signature (v1). Returns the event or null. */
export async function verifyWebhook(env, body, signature) {
  if (!signature || !env.STRIPE_WEBHOOK_SECRET) return null;
  const parts = Object.fromEntries(signature.split(',').map(p => p.split('=')));
  const timestamp = parts.t;
  const sig = parts.v1;
  if (!timestamp || !sig) return null;

  const encoder = new TextEncoder();
  const payload = `\( {timestamp}. \){new TextDecoder().decode(body)}`;
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(env.STRIPE_WEBHOOK_SECRET),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const mac = await crypto.subtle.sign('HMAC', key, encoder.encode(payload));
  const expected = [...new Uint8Array(mac)].map(b => b.toString(16).padStart(2, '0')).join('');

  // Constant-time compare
  if (expected.length !== sig.length) return null;
  let diff = 0;
  for (let i = 0; i < expected.length; i++) diff |= expected.charCodeAt(i) ^ sig.charCodeAt(i);
  if (diff !== 0) return null;

  return JSON.parse(new TextDecoder().decode(body));
}