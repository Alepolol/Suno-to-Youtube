import { addOne, validEvent } from '../counter.js';

const done = () => new Response(null, { status: 204 });

// POST /api/count {source, event}: adds 1 to today's total (see counter.js).
// Always answers the same, so a counting problem never bothers the user.
export async function count(request, env) {
  if (Number(request.headers.get('Content-Length') ?? 0) > 200) return done();
  // Stops one visitor from flooding the database that also holds Pro orders.
  // Cloudflare uses the IP for a minute to do this. We don't store it. If the
  // limiter is missing, nothing is counted: better no numbers than no shop.
  const ip = request.headers.get('CF-Connecting-IP') ?? 'unknown';
  if (!env.COUNT_LIMIT || !(await env.COUNT_LIMIT.limit({ key: ip })).success) return done();
  const text = await request.text();
  if (text.length > 200) return done();
  let body;
  try { body = JSON.parse(text); } catch { return done(); }
  if (!validEvent(body)) return done();
  try {
    await addOne(env, body.source, body.event);
  } catch (e) {
    console.error('count', e.message);
  }
  return done();
}
