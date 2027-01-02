import { claimOrder, checkKey } from './pro-api.js';

// Remembers this browser's Pro key and its last known status.
// If the server can't be reached, the last good status counts for 3 days,
// so a bad connection never takes Pro away from a paying user.

const KEY = 'optirender.proKey';
const STATUS = 'optirender.proStatus';
const OFFLINE_GRACE = 3 * 24 * 60 * 60 * 1000;

const read = (k) => {
  try {
    return localStorage.getItem(k);
  } catch {
    return null;
  }
};
const write = (k, v) => {
  try {
    v == null ? localStorage.removeItem(k) : localStorage.setItem(k, v);
  } catch {}
};

export const savedKey = () => read(KEY);

function remember(status) {
  write(STATUS, JSON.stringify({ ...status, checkedAt: Date.now() }));
  return status;
}

/** The current Pro status: {pro, plan, paidUntil, renews}. */
export async function refreshPro() {
  const key = savedKey();
  if (!key) return { pro: false };
  const s = await checkKey(key).catch(() => null);
  if (s && !s.error) return remember(s);
  if (s?.error && s.error.includes('not found')) {
    write(KEY, null);
    return remember({ pro: false });
  }
  // Offline or server trouble: trust the last answer for a while.
  const last = JSON.parse(read(STATUS) || '{"pro":false}');
  const fresh = Date.now() - (last.checkedAt ?? 0) < OFFLINE_GRACE;
  return { ...last, pro: !!last.pro && fresh && (last.paidUntil ?? 0) > Date.now() };
}

/** Saves a Pro key typed in by the user (moving to a new device). */
export async function useKey(key) {
  const s = await checkKey(key.trim());
  if (s.error) return s;
  write(KEY, key.trim());
  return remember(s);
}

/**
 * Back from Stripe's payment page with ?paid=<order>: swap the order for the
 * Pro key. Tries for about 30 seconds, since Stripe's confirmation can lag.
 */
export async function finishPayment(order) {
  for (let i = 0; i < 15; i++) {
    const r = await claimOrder(order).catch(() => ({ waiting: true }));
    if (r.key) {
      write(KEY, r.key);
      // The checkout operation has been completed; a later deliberate purchase is a new operation.
      try { for (const k of Object.keys(localStorage)) if (k.startsWith('optirender.checkout.')) localStorage.removeItem(k); } catch {}
      return remember(r);
    }
    if (!r.waiting) return r;
    await new Promise((ok) => setTimeout(ok, 2000));
  }
  return { error: 'Your payment is still being confirmed. Please reload this page in a minute.' };
}
