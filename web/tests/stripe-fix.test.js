// Stripe checks: webhooks must be signed by Stripe, and a buyer who comes
// back from Stripe gets Pro once Stripe says the session is paid.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { verifyWebhook } from '../worker/stripe.js';
import { claim } from '../worker/routes/claim.js';

const secret = 'whsec_test';
const sign = (body, ts) => `t=${ts},v1=${createHmac('sha256', secret).update(`${ts}.${body}`).digest('hex')}`;

test('webhook: only Stripe-signed, fresh messages are trusted', async () => {
  const env = { STRIPE_WEBHOOK_SECRET: secret };
  const body = JSON.stringify({ type: 'checkout.session.completed' });
  const bytes = new TextEncoder().encode(body);
  const now = Date.now();
  const ts = Math.floor(now / 1000);
  assert.ok(await verifyWebhook(env, bytes, sign(body, ts), now));
  assert.equal(await verifyWebhook(env, bytes, 't=' + ts + ',v1=' + 'a'.repeat(64), now), null, 'forged');
  assert.equal(await verifyWebhook(env, bytes, sign(body, ts - 600), now), null, 'too old');
  assert.equal(await verifyWebhook(env, bytes, null, now), null, 'unsigned');
  assert.equal(await verifyWebhook(env, new TextEncoder().encode(body + ' '), sign(body, ts), now), null, 'body changed');
});

// A tiny stand-in for the D1 database, enough for claim.
function fakeDb(sub) {
  const payments = new Set();
  const stmt = (sql) => ({
    bind: (...a) => ({
      first: async () => (sql.startsWith('SELECT * FROM subs') ? { ...sub } : null),
      run: async () => {
        if (sql.startsWith('INSERT OR IGNORE INTO payments')) {
          const fresh = !payments.has(a[0]);
          payments.add(a[0]);
          return { meta: { changes: fresh ? 1 : 0 } };
        }
        if (sql.startsWith('UPDATE subs')) {
          const keys = sql.slice('UPDATE subs SET '.length, sql.indexOf(' WHERE')).split(', ').map((k) => k.split(' ')[0]);
          keys.forEach((k, i) => (sub[k] = a[i]));
        }
        return { meta: { changes: 1 } };
      },
    }),
    run: async () => ({}),
  });
  return { prepare: stmt };
}

test('claim: a paid Stripe session turns into Pro, an unpaid one waits', async () => {
  for (const [payment_status, wantPro] of [['unpaid', false], ['paid', true]]) {
    const sub = { order_id: 'ORDER1', pro_key: 'KEY1', plan: 'monthly', status: 'created', first_purchase: 'cs_live_abc', claimed: 0 };
    const env = { DB: fakeDb(sub), STRIPE_SECRET_KEY: 'sk' };
    globalThis.fetch = async (url) => {
      assert.match(String(url), /checkout\/sessions\/cs_live_abc$/);
      return new Response(JSON.stringify({ id: 'cs_live_abc', payment_status, amount_total: 549, metadata: { order_id: 'ORDER1' } }));
    };
    const res = await claim(new Request('https://x/api/claim', { method: 'POST', body: JSON.stringify({ order: 'ORDER1' }) }), env);
    const out = await res.json();
    assert.equal(!!out.key, wantPro, JSON.stringify(out));
    if (wantPro) assert.equal(sub.status, 'active');
  }
});

test('claim: a session paid for a different order is ignored', async () => {
  const sub = { order_id: 'ORDER1', pro_key: 'KEY1', plan: 'monthly', status: 'created', first_purchase: 'cs_live_abc', claimed: 0 };
  globalThis.fetch = async () => new Response(JSON.stringify({ id: 'cs_live_abc', payment_status: 'paid', metadata: { order_id: 'OTHER' } }));
  const res = await claim(new Request('https://x/api/claim', { method: 'POST', body: JSON.stringify({ order: 'ORDER1' }) }), { DB: fakeDb(sub), STRIPE_SECRET_KEY: 'sk' });
  assert.deepEqual(await res.json(), { waiting: true });
});
