// Web Pro prices, in sen (100 = RM1). Same as Google Play for now.
// Change them here; old subscribers keep renewing at the price they bought.
export const PLANS = {
  monthly: { name: 'OptiRender Pro (monthly)', price: 549, days: 31 },
  yearly: { name: 'OptiRender Pro (yearly)', price: 5399, days: 366 },
  // Paid once, never renews, never ends.
  lifetime: { name: 'OptiRender Pro (lifetime)', price: 9990, lifetime: true },
};

// "Pro until" for lifetime buyers: the year 9999, so it never runs out.
export const FOREVER = 253402300799000;

export const DAY = 24 * 60 * 60 * 1000;
