// Talks to CHIP Collect (https://gate.chip-in.asia/api/v1).
// The secret key and brand id live in Cloudflare as secrets, never in code.

async function call(env, method, path, body) {
  const res = await fetch(`${env.CHIP_API}${path}`, {
    method,
    headers: { Authorization: `Bearer ${env.CHIP_SECRET_KEY}`, 'Content-Type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let data = null;
  try {
    data = text ? JSON.parse(text) : null;
  } catch {}
  if (!res.ok) {
    const err = new Error(`CHIP ${method} ${path} failed (${res.status})`);
    err.data = data;
    throw err;
  }
  return data;
}

/** A new CHIP payment page. [saveCard] keeps the card for renewals. */
export function createPurchase(env, { email, product, price, reference, saveCard, redirects, callback }) {
  return call(env, 'POST', '/purchases/', {
    brand_id: env.CHIP_BRAND_ID,
    client: { email },
    purchase: { currency: 'MYR', products: [{ name: product, price }] },
    reference,
    send_receipt: true,
    force_recurring: saveCard,
    success_redirect: redirects?.success,
    failure_redirect: redirects?.failure,
    cancel_redirect: redirects?.cancel,
    success_callback: callback,
  });
}

/** Charges [purchaseId] with the card saved on purchase [tokenId]. */
export const chargeSavedCard = (env, purchaseId, tokenId) =>
  call(env, 'POST', `/purchases/${purchaseId}/charge/`, { recurring_token: tokenId });

export const getPurchase = (env, id) => call(env, 'GET', `/purchases/${id}/`);

/** Forgets a saved card, so it can never be charged again. */
export const deleteSavedCard = (env, clientId, tokenId) =>
  call(env, 'DELETE', `/clients/${clientId}/recurring_tokens/${tokenId}/`);

/** CHIP's public key (PEM) for checking callbacks. Comes as a JSON string. */
export const publicKey = (env) => call(env, 'GET', '/public_key/');
