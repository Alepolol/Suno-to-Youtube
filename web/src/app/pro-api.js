// Calls to our small server (worker/). Each returns the parsed answer.

async function post(path, body) {
  const res = await fetch(path, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok && !data.error) data.error = 'Could not reach OptiRender. Check your internet and try again.';
  return data;
}

// Reuse a random checkout identity after network failure and page reload.
export async function startCheckout(plan,email) {
  const key='optirender.checkout.'+plan+'.'+email.trim().toLowerCase();
  let requestId=localStorage.getItem(key);
  if (!requestId) { requestId=crypto.randomUUID(); localStorage.setItem(key,requestId); }
  const result=await post('/api/stripe/checkout',{plan,email,requestId});
  if (result.resetCheckout) localStorage.removeItem(key);
  return result;
}
export const openPortal = key => post('/api/stripe/portal',{key});
export const claimOrder = order => {
  const key='optirender.claim.'+order;
  let nonce=localStorage.getItem(key);
  if (!nonce) { nonce=crypto.randomUUID(); localStorage.setItem(key,nonce); }
  return post('/api/claim',{order,nonce});
};
export const checkKey = (key) => post('/api/status', { key });
export const cancelRenewal = (key) => post('/api/cancel', { key });
