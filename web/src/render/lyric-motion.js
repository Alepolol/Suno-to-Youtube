// How a lyric line appears and leaves over time. A port of the Android
// app's lyric_motion_plan.dart and word_times.dart, so lines animate the
// same way. A plan is a list of { offset, duration, state }, where state
// says how the line looks: { alpha, dy, scale, chars, sungWords, shownWords, freshAlpha }.

const FULL = {};

export const lineWords = (text) => text.trim().split(/\s+/).filter(Boolean);

/** When each word lights up, in seconds after the line starts. */
export function resolveWordOffsets(text, known, seconds) {
  const words = lineWords(text);
  const n = words.length;
  if (!n) return [];
  const last = Math.max(0, seconds * 0.85);
  if (!known || known.length !== n || known.every((k) => k == null)) {
    const weights = words.map((w) => w.length + 2);
    const total = weights.reduce((a, b) => a + b, 0);
    const out = [];
    let t = 0;
    for (const w of weights) {
      out.push(t);
      t += (last * w) / total;
    }
    return out;
  }
  const out = new Array(n).fill(null);
  let floor = 0;
  for (let i = 0; i < n; i++) {
    if (known[i] == null) continue;
    out[i] = Math.min(Math.max(known[i], floor), last);
    floor = out[i];
  }
  let i = 0;
  while (i < n) {
    if (out[i] != null) { i++; continue; }
    let j = i;
    while (j < n && out[j] == null) j++;
    const from = i === 0 ? 0 : out[i - 1];
    const to = j < n ? out[j] : last;
    const gap = j - i;
    for (let g = 0; g < gap; g++) out[i + g] = i === 0 && g === 0 ? from : from + ((to - from) * (g + 1)) / (gap + 1);
    i = j;
  }
  return out;
}

function planWords(motion, text, seconds, known, step) {
  const n = lineWords(text).length;
  const kinetic = motion === 'kinetic';
  const at = (count, fresh = 1) => (kinetic ? { shownWords: count, freshAlpha: fresh } : { sungWords: count });
  if (!n || seconds < 0.2) return [{ offset: 0, duration: seconds, state: at(n) }];
  const times = resolveWordOffsets(text, known, seconds);
  const moments = [];
  for (let i = 0; i < n; i++) {
    const t = times[i];
    if (moments.length && t - moments[moments.length - 1][0] < step) moments[moments.length - 1][1] = i + 1;
    else moments.push([t, i + 1]);
  }
  const out = [];
  const add = (from, to, state) => { if (to - from > 0.0005) out.push({ offset: from, duration: to - from, state }); };
  add(0, moments[0][0], at(0));
  moments.forEach(([t, count], k) => {
    const end = k + 1 < moments.length ? moments[k + 1][0] : seconds;
    if (kinetic && end - t > step * 2) {
      add(t, t + step, at(count, 0.45));
      add(t + step, end, at(count));
    } else add(t, end, at(count));
  });
  return out;
}

/** The animation plan for one line of [seconds] length. */
export function planMotion(motion, text, seconds, { fps = 20, wordOffsets } = {}) {
  const step = 1 / fps;
  if (motion === 'karaoke' || motion === 'kinetic') return planWords(motion, text, seconds, wordOffsets, step);
  if (motion === 'none' || seconds < 0.4) return [{ offset: 0, duration: seconds, state: FULL }];
  const roomy = seconds >= 0.9;
  const frames = [];
  const durations = [];
  const anim = (states) => states.forEach((s) => { frames.push(s); durations.push(step); });
  const hold = () => { frames.push(FULL); durations.push(-1); };
  const fadeOut = () => (roomy ? [{ alpha: 0.66 }, { alpha: 0.33 }] : []);
  if (motion === 'fade') {
    anim([0.2, 0.4, 0.6, 0.8].map((a) => ({ alpha: a })));
    hold();
    anim(fadeOut());
  } else if (motion === 'slideUp') {
    anim([0.2, 0.4, 0.6, 0.8].map((p) => ({ alpha: p, dy: (1 - p) ** 2 * 0.8 })));
    hold();
    anim(fadeOut());
  } else if (motion === 'pop') {
    anim([{ alpha: 0.6, scale: 0.5 }, { scale: 0.8 }, { scale: 1.08 }, { scale: 1.02 }]);
    hold();
    anim(fadeOut());
  } else if (motion === 'typewriter') {
    const len = text.trim().length;
    const typeTime = Math.min(1, seconds * 0.5);
    const steps = Math.max(1, Math.min(12, len, Math.floor(typeTime / step)));
    for (let i = 1; i <= steps; i++) {
      frames.push({ chars: Math.ceil((len * i) / steps) });
      durations.push(i === steps ? -1 : typeTime / steps);
    }
    anim(fadeOut());
  }
  const fixed = durations.filter((d) => d > 0).reduce((a, b) => a + b, 0);
  const holdTime = Math.max(step, seconds - fixed);
  const out = [];
  let t = 0;
  frames.forEach((s, i) => {
    const d = durations[i] < 0 ? holdTime : durations[i];
    out.push({ offset: t, duration: d, state: s });
    t += d;
  });
  if (t > seconds && t > 0) {
    const k = seconds / t;
    return out.map((f) => ({ offset: f.offset * k, duration: f.duration * k, state: f.state }));
  }
  return out;
}

/** The state of a plan [into] seconds after the line starts. */
export function stateAt(plan, into) {
  for (const f of plan) if (into < f.offset + f.duration) return f.state;
  return plan[plan.length - 1]?.state ?? FULL;
}
