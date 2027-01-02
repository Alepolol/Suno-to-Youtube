// Lifetime Pro: one payment, Pro never ends, never renews, no card kept.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { PLANS, FOREVER } from '../worker/plans.js';
import { applyPayment, isPro, publicView } from '../worker/pro.js';
import { stripeCheckout } from '../worker/routes/stripe-checkout.js';

function fakeDb(sub) {
  const payments = new Set();
  return {
    prepare: (sql) => ({
      bind: (...a) => ({
        first: async () => ({ ...sub }),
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
    }),
  };
}

test('lifetime is RM99.90', () => {
  assert.equal(PLANS.lifetime.price, 9990);
  assert.equal(PLANS.lifetime.lifetime, true);
});

test('a lifetime payment gives Pro that never ends and never renews', async () => {
  const sub = { order_id: 'O1', plan: 'lifetime', status: 'created' };
  const env = { DB: fakeDb(sub) };
  assert.ok(await applyPayment(env, sub, { id: 'p1', status: 'paid', is_recurring_token: true, purchase: { total: 9990 } }));
  assert.equal(sub.paid_until, FOREVER);
  assert.equal(sub.token_id, undefined, 'no card kept');
  const in50years = Date.now() + 50 * 366 * 24 * 60 * 60 * 1000;
  assert.ok(isPro(sub, in50years));
  const view = publicView(sub);
  assert.equal(view.lifetime, true);
  assert.equal(view.renews, false);
  // The same payment twice changes nothing.
  assert.equal(await applyPayment(env, sub, { id: 'p1', status: 'paid', purchase: { total: 9990 } }), false);
});

test('monthly still adds 31 days', async () => {
  const sub = { order_id: 'O2', plan: 'monthly', status: 'created' };
  await applyPayment({ DB: fakeDb(sub) }, sub, { id: 'p2', status: 'paid', purchase: { total: 549 } });
  assert.ok(sub.paid_until < Date.now() + 32 * 24 * 60 * 60 * 1000);
  assert.equal(publicView(sub).lifetime, false);
});

test('Stripe checkout charges RM99.90 once for lifetime, and refuses made-up plans', async () => {
  const sent = [];
  globalThis.fetch = async (url, opts) => {
    sent.push(new URLSearchParams(opts.body));
    return new Response(JSON.stringify({ id: 'cs_test_1', url: 'https://checkout.stripe.com/x' }));
  };
  const env = { DB: fakeDb({}), STRIPE_SECRET_KEY: 'sk', SITE_URL: 'https://x' };
  const req = (plan) => new Request('https://x/api/stripe/checkout', { method: 'POST', body: JSON.stringify({ plan, email: 'a@b.co' }) });
  const ok = await stripeCheckout(req('lifetime'), env);
  assert.equal((await ok.json()).url, 'https://checkout.stripe.com/x');
  assert.equal(sent[0].get('mode'), 'payment');
  assert.equal(sent[0].get('line_items[0][price_data][unit_amount]'), '9990');
  assert.equal(sent[0].get('line_items[0][price_data][product_data][name]'), 'OptiRender Pro (lifetime)');
  for (const bad of ['toString', 'forever', '']) assert.equal((await stripeCheckout(req(bad), env)).status, 400);
});

test('after paying, the buyer comes back to the address they were on', async () => {
  let sent;
  globalThis.fetch = async (url, opts) => {
    sent = new URLSearchParams(opts.body);
    return new Response(JSON.stringify({ id: 'cs_test_2', url: 'https://checkout.stripe.com/x' }));
  };
  // SITE_URL is another address on purpose: it must not win.
  const env = { DB: fakeDb({}), STRIPE_SECRET_KEY: 'sk', SITE_URL: 'https://old.workers.dev' };
  await stripeCheckout(new Request('https://optirender.app/api/stripe/checkout', {
    method: 'POST', body: JSON.stringify({ plan: 'monthly', email: 'a@b.co' }),
  }), env);
  assert.match(sent.get('success_url'), /^https:\/\/optirender\.app\/\?paid=/);
  assert.equal(sent.get('cancel_url'), 'https://optirender.app/?payment=cancelled');
});
