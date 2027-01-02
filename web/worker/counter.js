// The anonymous counter: how many times each step happened, per day.
//
// It stores ONLY totals, e.g. "2027-01-03, web, render_done: 12". No names,
// no IDs, no IP addresses, no songs or file names. So it can't say who did
// something, or whether two steps were the same person.

// Anything not on these lists is ignored, so nobody can store their own text.
export const SOURCES = ['web', 'android', 'android-test'];
export const EVENTS = [
  'open', // page or app opened
  'first_open', // app opened for the first time on this phone (Android only)
  'song', // a song was picked
  'cover', // a cover was picked
  'render_start',
  'render_done',
  'render_fail',
  'render_cancel',
  'paywall', // the Pro screen was opened
  'checkout', // the payment page was asked for
  'purchase', // Google Play confirmed a new purchase (web sales are in "payments")
];

export function validEvent(body) {
  return SOURCES.includes(body?.source) && EVENTS.includes(body?.event);
}

/** Today's date in Malaysia, e.g. "2027-01-03". */
export const malaysiaDay = (now = Date.now()) => new Date(now + 8 * 60 * 60 * 1000).toISOString().slice(0, 10);

// Made the first time it's needed, so nobody has to run anything by hand.
let ready = null;
function table(env) {
  ready ??= env.DB.prepare(
    `CREATE TABLE IF NOT EXISTS daily_counts (
      day TEXT NOT NULL, source TEXT NOT NULL, event TEXT NOT NULL, n INTEGER NOT NULL,
      PRIMARY KEY (day, source, event)) WITHOUT ROWID`,
  ).run().catch((e) => { ready = null; throw e; }); // try again next time
  return ready;
}

export async function addOne(env, source, event, now) {
  await table(env);
  await env.DB.prepare(
    `INSERT INTO daily_counts (day, source, event, n) VALUES (?, ?, ?, 1)
     ON CONFLICT (day, source, event) DO UPDATE SET n = n + 1`,
  ).bind(malaysiaDay(now), source, event).run();
}
