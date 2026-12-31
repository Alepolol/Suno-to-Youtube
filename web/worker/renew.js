import { PLANS, DAY } from './plans.js';
import { createPurchase, chargeSavedCard } from './chip.js';
import { dueForRenewal, update } from './db.js';
import { applyPayment } from './pro.js';

// Runs once a day (cron). CHIP does not renew by itself, so we charge each
// saved card a day before its Pro time runs out. A failed card is tried
// again each day; three days after the paid time ends, Pro stops.

const GRACE = 3 * DAY;

export async function renewAll(env, now = Date.now()) {
  const due = await dueForRenewal(env, now + DAY);
  for (const sub of due) {
    if (sub.last_charge && now - sub.last_charge < 20 * 60 * 60 * 1000) continue; // once a day
    if ((sub.paid_until ?? 0) + GRACE < now) {
      await update(env, sub.order_id, { status: 'ended' });
      continue;
    }
    await update(env, sub.order_id, { last_charge: now });
    try {
      const plan = PLANS[sub.plan];
      const p = await createPurchase(env, {
        email: sub.email, product: plan.name, price: plan.price, reference: sub.order_id,
        saveCard: false, callback: env.SITE_URL ? `${env.SITE_URL}/api/chip/callback` : undefined,
      });
      const charged = await chargeSavedCard(env, p.id, sub.token_id);
      // "paid" now, or "pending_charge" (the callback will finish it).
      if (charged.status === 'paid') await applyPayment(env, sub, charged);
    } catch (e) {
      const code = e.data?.code ?? e.data?.__all__?.[0]?.code;
      // A dead card: stop trying it. The buyer can pay again from the app.
      const fields = { status: 'past_due' };
      if (JSON.stringify(e.data ?? '').includes('invalid_recurring_token') || code === 'invalid_recurring_token') {
        fields.token_id = null;
      }
      await update(env, sub.order_id, fields);
    }
  }
}
