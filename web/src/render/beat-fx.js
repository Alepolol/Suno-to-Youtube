import { lastBefore } from './beats.js';

// What the beat does to the picture at time [t]. Each hit kicks in at
// once and dies away quickly, like a light show.
//   pulse: the picture jumps a little bigger on each kick
//   flash: a white flash on each snare or clap
//   shake: the picture jolts on each kick
// Every effect gets a big hit on a drop.

export const BEAT_STYLES = { pulse: 'Pulse', flash: 'Flash', both: 'Pulse + flash', shake: 'Shake' };

function hit(times, sizes, t, fade) {
  const i = lastBefore(times, t);
  if (i < 0) return { amount: 0, i };
  const ago = t - times[i];
  return { amount: ago > fade * 6 ? 0 : (sizes ? sizes[i] : 1) * Math.exp(-ago / fade), i };
}

/** { scale, dx, dy, flash } with dx, dy as a share of the frame size. */
export function beatFx(beats, style, t) {
  const kick = hit(beats.kicks, beats.kickSize, t, 0.12);
  const snare = hit(beats.snares, beats.snareSize, t, 0.09);
  const drop = hit(beats.drops, null, t, 0.6);
  const fx = { scale: 1, dx: 0, dy: 0, flash: 0 };
  if (style === 'pulse' || style === 'both') fx.scale = 1 + 0.045 * kick.amount + 0.1 * drop.amount;
  if (style === 'flash' || style === 'both') fx.flash = Math.min(0.6, 0.16 * snare.amount + 0.45 * drop.amount);
  if (style === 'shake') {
    // Each kick jolts in its own direction (same every time, so the
    // preview and the video match).
    const a = kick.i * 2.399; // golden angle
    const power = 0.012 * kick.amount + 0.025 * drop.amount;
    fx.scale = 1.04 + 0.05 * drop.amount; // a little zoom hides the edges
    fx.dx = Math.cos(a) * power;
    fx.dy = Math.sin(a) * power;
  }
  return fx;
}
