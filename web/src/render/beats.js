// Finds the beats in a song, so the picture can move with the music.
// Runs once per song on the device (no server, no AI): about a second
// for a 4-minute song. Gives three lists:
//   kicks:  low thumps (kick drum, bass hits), with how hard each is (0..1)
//   snares: sharp high hits (snare, claps)
//   drops:  moments the song suddenly gets much louder after a quieter part

const HOP = 512; // about 11 ms at 48 kHz

function bandEnergies(samples, sampleRate) {
  const frames = Math.floor(samples.length / HOP);
  const low = new Float32Array(frames);
  const high = new Float32Array(frames);
  const all = new Float32Array(frames);
  const aLow = 1 - Math.exp((-2 * Math.PI * 150) / sampleRate);
  const aMid = 1 - Math.exp((-2 * Math.PI * 1500) / sampleRate);
  let lp = 0, mp = 0;
  for (let f = 0; f < frames; f++) {
    let el = 0, eh = 0, ea = 0;
    for (let i = f * HOP, end = i + HOP; i < end; i++) {
      const x = samples[i];
      lp += aLow * (x - lp);
      mp += aMid * (x - mp);
      const h = x - mp;
      el += lp * lp;
      eh += h * h;
      ea += x * x;
    }
    low[f] = el / HOP;
    high[f] = eh / HOP;
    all[f] = ea / HOP;
  }
  return { low, high, all };
}

/** How sharply each frame gets louder (only rises count). */
function rises(energy) {
  const out = new Float32Array(energy.length);
  let prev = Math.log1p(energy[0] * 1000);
  for (let i = 1; i < energy.length; i++) {
    const c = Math.log1p(energy[i] * 1000);
    out[i] = Math.max(0, c - prev);
    prev = c;
  }
  return out;
}

/** Peaks that stand out from the last half second or so. */
function peaks(rise, fps, minGap) {
  const half = Math.round(fps * 0.4);
  const near = Math.round(fps * 0.05);
  const gap = Math.round(fps * minGap);
  const times = [];
  const sizes = [];
  const prefix = new Float64Array(rise.length + 1);
  for (let i = 0; i < rise.length; i++) prefix[i + 1] = prefix[i] + rise[i];
  let last = -Infinity;
  for (let i = 0; i < rise.length; i++) {
    const from = Math.max(0, i - half), to = Math.min(rise.length, i + half);
    const mean = (prefix[to] - prefix[from]) / (to - from);
    const v = rise[i];
    if (v < mean * 1.6 + 0.02 || i - last < gap) continue;
    let top = true;
    for (let k = Math.max(0, i - near); k <= Math.min(rise.length - 1, i + near); k++) {
      if (rise[k] > v) { top = false; break; }
    }
    if (!top) continue;
    times.push(i / fps);
    sizes.push(v);
    last = i;
  }
  // Hit strength 0..1, measured against the song's own strong hits.
  const sorted = [...sizes].sort((a, b) => a - b);
  const strong = sorted[Math.floor(sorted.length * 0.9)] || 1;
  // Every hit shows; louder ones show more.
  return { times: Float32Array.from(times), sizes: Float32Array.from(sizes.map((s) => Math.min(1, 0.35 + 0.65 * (s / strong)))) };
}

/** Moments the song jumps from quiet to loud, at least 15 s apart. */
function findDrops(all, fps) {
  const sec = Math.round(fps);
  const perSec = [];
  for (let i = 0; i + sec <= all.length; i += sec) {
    let s = 0;
    for (let k = i; k < i + sec; k++) s += all[k];
    perSec.push(s / sec);
  }
  const loudest = Math.max(...perSec, 1e-9);
  const avg = (a, b) => {
    let s = 0;
    for (let k = a; k < b; k++) s += perSec[k];
    return s / (b - a);
  };
  const drops = [];
  for (let i = 4; i + 2 <= perSec.length; i++) {
    const before = avg(i - 4, i);
    const after = avg(i, i + 2);
    if (after > before * 2.5 && after > loudest * 0.35 && (!drops.length || i - drops[drops.length - 1] >= 15)) drops.push(i);
  }
  // Land on the first big hit around the jump: the first frame that gets
  // to half of the loudest frame nearby.
  return Float32Array.from(drops.slice(0, 6).map((s) => {
    const from = Math.max(0, (s - 1) * sec), to = Math.min(all.length, (s + 2) * sec);
    let top = 0;
    for (let k = from; k < to; k++) top = Math.max(top, all[k]);
    let k = from;
    while (k < to - 1 && all[k] < top * 0.5) k++;
    return k / fps;
  }));
}

export function findBeats(samples, sampleRate) {
  const fps = sampleRate / HOP;
  const { low, high, all } = bandEnergies(samples, sampleRate);
  const kicks = peaks(rises(low), fps, 0.25);
  const snares = peaks(rises(high), fps, 0.18);
  return { kicks: kicks.times, kickSize: kicks.sizes, snares: snares.times, snareSize: snares.sizes, drops: findDrops(all, fps) };
}

/** Index of the last time in [times] at or before [t], or -1. */
export function lastBefore(times, t) {
  let lo = 0, hi = times.length - 1, ans = -1;
  while (lo <= hi) {
    const mid = (lo + hi) >> 1;
    if (times[mid] <= t) { ans = mid; lo = mid + 1; } else hi = mid - 1;
  }
  return ans;
}
