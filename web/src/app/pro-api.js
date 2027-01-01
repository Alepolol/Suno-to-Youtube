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

export const startCheckout = (plan, email) => post('/api/stripe/checkout', { plan, email });
export const claimOrder = (order) => post('/api/claim', { order });
export const checkKey = (key) => post('/api/status', { key });
export const cancelRenewal = (key) => post('/api/cancel', { key });
