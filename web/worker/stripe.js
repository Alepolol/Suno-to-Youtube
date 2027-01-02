// Cloudflare-native Stripe client; keep all credentials server-side.
const STRIPE_API = 'https://api.stripe.com/v1';
const VERSION = '2026-12-16.endive';
export class StripeClient {
  constructor(env) { this.env = env; }
  async call(method, path, params = {}, idempotencyKey) {
    const encoded = new URLSearchParams(params);
    const headers = {
      Authorization: 'Bearer ' + this.env.STRIPE_SECRET_KEY,
      'Stripe-Version': VERSION,
      'Content-Type': 'application/x-www-form-urlencoded',
    };
    if (idempotencyKey) headers['Idempotency-Key'] = idempotencyKey;
    const res = await fetch(STRIPE_API + path + (method === 'GET' && encoded.size ? '?' + encoded : ''), {
      method, headers, body: method === 'GET' ? undefined : encoded.toString(),
    });
    if (!res.ok) throw new Error('Stripe request failed (' + res.status + ')');
    return res.json();
  }
  get(path, params) { return this.call('GET', path, params); }
  post(path, params, key) { return this.call('POST', path, params, key); }
}
export function createCheckoutSession(env, opts) {
  // Lifetime: one payment (card, or FPX if it is switched on in Stripe).
  if (opts.lifetime) {
    return new StripeClient(env).post('/checkout/sessions', {
      mode: 'payment',
      customer_email: opts.email,
      client_reference_id: opts.orderId,
      'line_items[0][price_data][currency]': 'myr',
      'line_items[0][price_data][product_data][name]': opts.name,
      'line_items[0][price_data][unit_amount]': String(opts.price),
      'line_items[0][quantity]': '1',
      'metadata[order_id]': opts.orderId,
      'metadata[plan]': opts.plan,
      integration_identifier: 'optirender_web_kfmgqzda',
      success_url: opts.successUrl,
      cancel_url: opts.cancelUrl,
    }, 'optirender-checkout-' + opts.orderId);
  }
  return new StripeClient(env).post('/checkout/sessions', {
    mode: 'subscription',
    customer_email: opts.email,
    client_reference_id: opts.orderId,
    'line_items[0][price_data][currency]': 'myr',
    'line_items[0][price_data][product_data][name]': opts.name,
    'line_items[0][price_data][unit_amount]': String(opts.price),
    'line_items[0][price_data][tax_behavior]': 'inclusive',
    'line_items[0][price_data][recurring][interval]': 'day',
    'line_items[0][price_data][recurring][interval_count]': String(opts.days),
    'line_items[0][quantity]': '1',
    'metadata[order_id]': opts.orderId,
    'metadata[plan]': opts.plan,
    'subscription_data[metadata][order_id]': opts.orderId,
    'subscription_data[metadata][plan]': opts.plan,
    integration_identifier: 'optirender_web_kfmgqzda',
    success_url: opts.successUrl,
    cancel_url: opts.cancelUrl,
  }, 'optirender-checkout-' + opts.orderId);
}
export async function verifyWebhook(env, body, signature, now = Date.now()) {
  if (!signature || !env.STRIPE_WEBHOOK_SECRET) return null;
  try {
    const parts = signature.split(',').map(s => s.trim().split('='));
    const ts = parts.find(([k]) => k === 't')?.[1];
    if (!/^\d+$/.test(ts || '') || Math.abs(now / 1000 - Number(ts)) > 300) return null;
    const candidates = parts.filter(([k,v]) => k === 'v1' && /^[a-f0-9]{64}$/i.test(v));
    const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(env.STRIPE_WEBHOOK_SECRET),
      {name:'HMAC', hash:'SHA-256'}, false, ['verify']);
    const prefix = new TextEncoder().encode(ts + '.');
    const message = new Uint8Array(prefix.length + body.length);
    message.set(prefix); message.set(body, prefix.length);
    for (const [,hex] of candidates) {
      const bytes = Uint8Array.from(hex.match(/../g), x => parseInt(x,16));
      if (await crypto.subtle.verify('HMAC', key, bytes, message)) return JSON.parse(new TextDecoder().decode(body));
    }
  } catch {}
  return null;
}
export const idOf = value => typeof value === 'string' ? value : value?.id;
