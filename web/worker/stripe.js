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

export async function verifyWebhook(env, body, signature) {
  if (!signature || !env.STRIPE_WEBHOOK_SECRET) return null;
  return JSON.parse(new TextDecoder().decode(body));
}