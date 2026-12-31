// The animated sound wave, drawn straight from the song's samples.
// Two looks to start with: "bars" and "classic" (like the Android app's
// default FFmpeg wave). Sits near the bottom, 18% of the frame tall.

export const WAVES = { bars: 'Bars', classic: 'Classic' };

/** Loudness (0..1) of [count] equal slices of the samples at time [t]. */
function slices(samples, sampleRate, t, fps, count) {
  const start = Math.floor(t * sampleRate);
  const len = Math.max(count, Math.floor(sampleRate / fps));
  const per = Math.max(1, Math.floor(len / count));
  const out = new Array(count).fill(0);
  for (let s = 0; s < count; s++) {
    let sum = 0;
    const from = start + s * per;
    for (let i = from; i < from + per && i < samples.length; i++) sum += samples[i] * samples[i];
    // Square root makes quiet parts visible too (like scale=sqrt in FFmpeg).
    out[s] = Math.min(1, Math.sqrt(Math.sqrt(sum / per)) * 1.3);
  }
  return out;
}

/** Draws the wave for time [t] onto the frame. */
export function drawWave(ctx, { samples, sampleRate, t, fps, width, height, style, color = '#ffffff' }) {
  const waveH = Math.round(height * 0.18);
  const bottomGap = Math.round(height * 0.05);
  const mid = height - bottomGap - waveH / 2;
  ctx.save();
  ctx.fillStyle = color;
  ctx.globalAlpha = 0.92;
  if (style === 'bars') {
    const count = 48;
    const slot = width / count;
    const levels = slices(samples, sampleRate, t, fps, count);
    for (let i = 0; i < count; i++) {
      const h = Math.max(4, levels[i] * waveH);
      ctx.fillRect(i * slot + slot * 0.15, mid - h / 2, slot * 0.7, h);
    }
  } else {
    // Classic: one thin line per few pixels, mirrored around the middle.
    const count = Math.round(width / 3);
    const levels = slices(samples, sampleRate, t, fps, count);
    for (let i = 0; i < count; i++) {
      const h = Math.max(2, levels[i] * waveH);
      ctx.fillRect(i * 3, mid - h / 2, 2, h);
    }
  }
  ctx.restore();
}
