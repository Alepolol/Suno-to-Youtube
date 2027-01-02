const STRIPE_API = 'https://api.stripe.com/v1';

async function stripeCall(env, method, path, body) {
  const url = STRIPE_API + path;
  const res = await fetch(url, {
    method: method,
    headers: {
      Authorization: 'Bearer ' + env.STRIPE_SECRET_KEY,
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: body ? new URLSearchParams(body).toString() : undefined,
  });
  const data = await res.json().catch(() => null);
  if (!res.ok) {
    const err = new Error('Stripe ' + method + ' ' + path + ' failed (' + res.status + '): ' + JSON.stringify(data));
    err.data = data;
    throw err;
  }
  return data;
}

export function createCheckoutSession(env, opts) {
  const email = opts.email;
  const plan = opts.plan;
  const price = opts.price;
  const orderId = opts.orderId;
  const successUrl = opts.successUrl;
  const cancelUrl = opts.cancelUrl;

  const body = {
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
  };

  return stripeCall(env, 'POST', '/checkout/sessions', body);
}

/** Reads a Checkout Session straight from Stripe (with our secret key, so it can be trusted). */
export const getCheckoutSession = (env, id) => stripeCall(env, 'GET', '/checkout/sessions/' + encodeURIComponent(id));

/**
 * Checks that a webhook really came from Stripe: Stripe signs
 * "timestamp.body" with the endpoint's signing secret (HMAC SHA-256).
 * Anything unsigned, wrongly signed or older than 5 minutes is refused.
 */
export async function verifyWebhook(env, body, signature, now = Date.now()) {
  if (!signature || !env.STRIPE_WEBHOOK_SECRET) return null;
  try {
    const parts = signature.split(',').map((s) => s.trim().split('='));
    const ts = parts.find(([k]) => k === 't')?.[1];
    if (!/^\d+$/.test(ts || '') || Math.abs(now / 1000 - Number(ts)) > 300) return null;
    const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(env.STRIPE_WEBHOOK_SECRET),
      { name: 'HMAC', hash: 'SHA-256' }, false, ['verify']);
    const prefix = new TextEncoder().encode(ts + '.');
    const message = new Uint8Array(prefix.length + body.length);
    message.set(prefix);
    message.set(body, prefix.length);
    for (const [k, hex] of parts) {
      if (k !== 'v1' || !/^[a-f0-9]{64}$/i.test(hex || '')) continue;
      const bytes = Uint8Array.from(hex.match(/../g), (x) => parseInt(x, 16));
      if (await crypto.subtle.verify('HMAC', key, bytes, message)) return JSON.parse(new TextDecoder().decode(body));
    }
  } catch {}
  return null;
}
