// A real in-memory database that behaves like Cloudflare's D1, for tests.
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';

export function mockDB() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../worker/schema.sql', import.meta.url), 'utf8'));
  const wrap = (sql, args = []) => ({
    bind: (...v) => wrap(sql, v),
    first: async () => db.prepare(sql).get(...args) ?? null,
    all: async () => ({ results: db.prepare(sql).all(...args) }),
    exec: () => ({ meta: { changes: Number(db.prepare(sql).run(...args).changes) } }),
    run: async () => wrap(sql, args).exec(),
  });
  return {
    prepare: (sql) => wrap(sql),
    batch: async (xs) => {
      db.exec('BEGIN');
      try { const r = xs.map((x) => x.exec()); db.exec('COMMIT'); return r; } catch (e) { db.exec('ROLLBACK'); throw e; }
    },
  };
}
