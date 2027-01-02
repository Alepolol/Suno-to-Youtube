// The anonymous counter stores totals only, and never lets junk in.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { malaysiaDay, validEvent } from '../worker/counter.js';
import { count } from '../worker/routes/count.js';

function fakeEnv({ allowed = true, broken = false } = {}) {
  const saved = [];
  return {
    saved,
    COUNT_LIMIT: { limit: async () => ({ success: allowed }) },
    DB: {
      prepare: (sql) => ({
        run: async () => { if (broken) throw new Error('down'); },
        bind: (...a) => ({ run: async () => { assert.match(sql, /daily_counts/); saved.push(a); } }),
      }),
    },
  };
}
const ask = (body) => new Request('https://x/api/count', {
  method: 'POST',
  headers: { 'CF-Connecting-IP': '203.0.113.9' },
  body: typeof body === 'string' ? body : JSON.stringify(body),
});

test('the day follows Malaysian time', () => {
  assert.equal(malaysiaDay(Date.parse('2027-01-02T15:59:00Z')), '2027-01-02');
  assert.equal(malaysiaDay(Date.parse('2027-01-02T16:00:00Z')), '2027-01-03');
});

test('only known steps from known places count', () => {
  assert.ok(validEvent({ source: 'web', event: 'render_done' }));
  for (const bad of [null, {}, { source: 'web', event: 'x' }, { source: 'x', event: 'open' }, { source: 'web', event: ['open'] }]) {
    assert.ok(!validEvent(bad));
  }
});

test('saves the day, place and step, and nothing about the visitor', async () => {
  const env = fakeEnv();
  const res = await count(ask({ source: 'web', event: 'song', email: 'a@b.co', file: 'my song.mp3' }), env);
  assert.equal(res.status, 204);
  assert.equal(env.saved.length, 1);
  assert.deepEqual(env.saved[0], [malaysiaDay(), 'web', 'song']);
});

test('junk, long messages and floods are ignored quietly', async () => {
  const env = fakeEnv();
  for (const b of ['not json', 'null', JSON.stringify({ source: 'web', event: 'open', x: 'y'.repeat(300) })]) {
    assert.equal((await count(ask(b), env)).status, 204);
  }
  const flooded = fakeEnv({ allowed: false });
  await count(ask({ source: 'web', event: 'open' }), flooded);
  const noLimiter = { ...fakeEnv(), COUNT_LIMIT: undefined };
  await count(ask({ source: 'web', event: 'open' }), noLimiter);
  assert.equal(env.saved.length + flooded.saved.length + noLimiter.saved.length, 0);
});

test('a database problem never reaches the user', async () => {
  // A fresh copy, so the "table is ready" memory of the tests above is gone.
  const { addOne } = await import('../worker/counter.js?fresh');
  await assert.rejects(addOne(fakeEnv({ broken: true }), 'web', 'open'));
  const env = fakeEnv();
  env.DB.prepare = () => ({ run: async () => {}, bind: () => ({ run: async () => { throw new Error('down'); } }) });
  assert.equal((await count(ask({ source: 'web', event: 'open' }), env)).status, 204);
});
