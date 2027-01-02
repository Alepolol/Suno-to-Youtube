// Lifetime Pro: one payment, Pro never ends, never renews.
// Monthly and yearly: card subscriptions that keep the price bought at.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { PLANS, FOREVER, DAY } from '../worker/plans.js';
import { isPro, publicView } from '../worker/pro.js';
import { findByOrder } from '../worker/db.js';
import { stripeCheckout } from '../worker/routes/stripe-checkout.js';
import { claim } from '../worker/routes/claim.js';
import { status } from '../worker/routes/status.js';
import { checkRenewals } from '../worker/renew.js';
import { stripeByOrder } from '../worker/stripe-db.js';
import { mockDB } from './mock-db.js';

const SITE = 'https://optirender.app';
const post = (path, body, site = SITE) => new Request(site + path, { method: 'POST', body: JSON.stringify(body) });

/** A pretend Stripe that remembers what it was asked to make. */
function fakeStripe() {
  const s = { created: [], objects: {} };
  globalThis.fetch = async (url, opts) => {
    const path = String(url).replace('https://api.stripe.com/v1/', '');
    if (opts.method === 'POST' && path === 'checkout/sessions') {
      const p = Object.fromEntries(new URLSearchParams(opts.body));
      s.created.push(p);
      const id = `cs_test_${s.created.length}`;
      s.objects[`checkout/sessions/${id}`] = {
        id, url: `https://checkout.stripe.com/${id}`, status: 'open', payment_status: 'unpaid', mode: p.mode, currency: 'myr',
        amount_total: Number(p['line_items[0][price_data][unit_amount]']), client_reference_id: p.client_reference_id,
        metadata: { order_id: p['metadata[order_id]'], plan: p['metadata[plan]'] },
      };
      return Response.json(s.objects[`checkout/sessions/${id}`]);
    }
    return s.objects[path] ? Response.json(s.objects[path]) : new Response('{}', { status: 404 });
  };
  return s;
}
const newEnv = () => ({ DB: mockDB(), STRIPE_SECRET_KEY: 'sk_live_x', STRIPE_WEBHOOK_SECRET: 'w', SITE_URL: 'https://elsewhere.example' });
const buy = async (env, plan, requestId = randomUUID(), site = SITE) => {
  const res = await stripeCheckout(post('/api/stripe/checkout', { plan, email: 'A@b.co', requestId }, site), env);
  return { status: res.status, ...(await res.json()), order: 'stripe-' + requestId, requestId };
};
/** Marks a subscription checkout as paid until [end] (seconds). */
function paySubscription(s, order, plan, price, end, invoice = 'in_1') {
  Object.assign(s.objects['checkout/sessions/cs_test_1'], { payment_status: 'paid', status: 'complete', subscription: 'sub_1' });
  s.objects['subscriptions/sub_1'] = {
    id: 'sub_1', status: 'active', cancel_at_period_end: false, metadata: { order_id: order, plan }, latest_invoice: invoice,
    items: { data: [{ id: 'si_1', quantity: 1, price: { currency: 'myr', unit_amount: price, recurring: { interval: 'day', interval_count: PLANS[plan].days } } }] },
  };
  s.objects[`invoices/${invoice}`] = {
    id: invoice, status: 'paid', currency: 'myr', amount_paid: price, parent: { subscription_details: { subscription: 'sub_1' } },
    lines: { data: [{ amount: price, period: { end }, parent: { subscription_item_details: { subscription_item: 'si_1', proration: false } } }] },
  };
}

test('lifetime is one payment of RM99.90; monthly and yearly are subscriptions', async () => {
  const s = fakeStripe(), env = newEnv();
  for (const plan of ['lifetime', 'monthly', 'yearly']) assert.equal((await buy(env, plan)).status, 200);
  const [life, month, year] = s.created;
  assert.equal(life.mode, 'payment');
  assert.equal(life['line_items[0][price_data][unit_amount]'], '9990');
  assert.ok(!Object.keys(life).some((k) => k.includes('recurring')));
  assert.equal(month.mode, 'subscription');
  assert.equal(month['line_items[0][price_data][recurring][interval_count]'], '31');
  assert.equal(year['line_items[0][price_data][recurring][interval_count]'], '366');
  for (const bad of ['toString', 'forever', '']) assert.equal((await buy(env, bad)).status, 400);
});

test('buyers come back to the address they were on, and only our addresses can sell', async () => {
  const s = fakeStripe(), env = newEnv();
  const old = 'https://suno-to-youtube.alif-060.workers.dev';
  await buy(env, 'monthly');
  await buy(env, 'lifetime', randomUUID(), old);
  assert.match(s.created[0].success_url, /^https:\/\/optirender\.app\/\?paid=stripe-/);
  assert.ok(s.created[1].success_url.startsWith(old + '/?paid='));
  for (const bad of ['https://evil.example', 'https://optirender.app.evil.example', 'http://optirender.app']) {
    assert.equal((await buy(env, 'monthly', randomUUID(), bad)).status, 400, bad);
  }
});

test('tapping Get Pro twice opens the same checkout', async () => {
  for (const plan of ['lifetime', 'monthly']) {
    const s = fakeStripe(), env = newEnv();
    const a = await buy(env, plan);
    const b = await buy(env, plan, a.requestId);
    assert.equal(a.url, b.url);
    assert.equal(s.created.length, 1, plan);
  }
});

test('a paid lifetime order gives Pro that never ends, once', async () => {
  const s = fakeStripe(), env = newEnv();
  const { order } = await buy(env, 'lifetime');
  const ask = (nonce) => claim(post('/api/claim', { order, nonce }), env).then((r) => r.json());
  const me = randomUUID();
  assert.deepEqual(await ask(me), { waiting: true }, 'not paid yet');
  s.objects['checkout/sessions/cs_test_1'].payment_status = 'paid';
  const got = await ask(me);
  assert.ok(got.key && got.pro && got.lifetime && !got.renews);
  assert.equal((await findByOrder(env, order)).paid_until, FOREVER);
  assert.ok(isPro(await findByOrder(env, order), Date.now() + 18000 * DAY));
  assert.equal((await ask(me)).key, got.key, 'the same browser may ask again');
  assert.ok((await ask(randomUUID())).error, 'someone else may not');
});

test('a paid subscription gives Pro and renews, even if the price changed since', async () => {
  const s = fakeStripe(), env = newEnv();
  const { order } = await buy(env, 'monthly');
  const end = Math.floor(Date.now() / 1000) + 31 * 86400;
  paySubscription(s, order, 'monthly', 549, end);
  const got = await (await claim(post('/api/claim', { order, nonce: randomUUID() }), env)).json();
  assert.ok(got.key && got.pro && got.renews && got.stripeSubscription);
  const before = PLANS.monthly.price;
  PLANS.monthly.price = 999;
  try {
    // The next month is paid at the old price, and Stripe's message got lost.
    await env.DB.prepare('UPDATE subs SET paid_until = ?').bind(Date.now() - 1000).run();
    paySubscription(s, order, 'monthly', 549, end + 31 * 86400, 'in_2');
    await checkRenewals(env);
    assert.equal((await findByOrder(env, order)).paid_until, (end + 31 * 86400) * 1000);
  } finally { PLANS.monthly.price = before; }
});

test('an unpaid renewal does not extend Pro', async () => {
  const s = fakeStripe(), env = newEnv();
  const { order } = await buy(env, 'monthly');
  paySubscription(s, order, 'monthly', 549, Math.floor(Date.now() / 1000) + 100);
  const { key } = await (await claim(post('/api/claim', { order, nonce: randomUUID() }), env)).json();
  await env.DB.prepare('UPDATE subs SET paid_until = ?').bind(Date.now() - 1000).run();
  s.objects['subscriptions/sub_1'].status = 'past_due';
  s.objects['subscriptions/sub_1'].latest_invoice = 'in_2';
  s.objects['invoices/in_2'] = { ...s.objects['invoices/in_1'], id: 'in_2', status: 'open' };
  const now = await (await status(post('/api/status', { key }), env)).json();
  assert.equal(now.pro, false);
});

test('someone who bought a single month before renewals existed keeps it, and is never charged', async () => {
  fakeStripe();
  const env = newEnv();
  const until = Date.now() + 20 * DAY;
  await env.DB.prepare("INSERT INTO subs (order_id,pro_key,email,plan,status,paid_until,claimed,first_purchase,created_at) VALUES ('old','a-long-enough-old-pro-key','x@y.z','monthly','active',?,1,'cs_live_old',0)").bind(until).run();
  const seen = await (await status(post('/api/status', { key: 'a-long-enough-old-pro-key' }), env)).json();
  assert.deepEqual([seen.pro, seen.renews, seen.stripeSubscription, seen.paidUntil], [true, false, false, until]);
  assert.equal(publicView(await findByOrder(env, 'old'), await stripeByOrder(env, 'old')).renews, false);
});
