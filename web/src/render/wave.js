import { waveFill } from './themes.js';

// The animated sound wave, drawn straight from the song's samples.
// Six looks like the Android app. Classic is free, the rest Pro.
// Sits near the bottom, 18% of the frame tall.

// Same names and order as the Android app (wave_style.dart).
export const WAVES = {
  classic: 'Classic', line: 'Line', led: 'LED', peaks: 'Peaks', bars: 'Equaliser', skyline: 'Skyline',
};
export const FREE_WAVES = ['classic'];

/** Loudness (0..1) of [count] equal slices of the samples at time [t]. */
function slices(samples, sampleRate, t, fps, count) {
  const start = Math.floor(t * sampleRate);
  const len = Math.max(count, Math.floor(sampleRate / fps));
  const per = Math.max(1, Math.floor(len / count));
  const out = new Array(count);
  for (let s = 0; s < count; s++) {
    let sum = 0;
    const from = start + s * per;
    for (let i = from; i < from + per && i < samples.length; i++) sum += samples[i] * samples[i];
    // Square root makes quiet parts visible too (like scale=sqrt in FFmpeg).
    out[s] = Math.min(1, Math.sqrt(Math.sqrt(sum / per)) * 1.3);
  }
  return out;
}

/** Signed samples for line styles, [count] points across the width. */
function points(samples, sampleRate, t, fps, count) {
  const start = Math.floor(t * sampleRate);
  const step = Math.max(1, Math.floor(sampleRate / fps / count));
  return Array.from({ length: count }, (_, i) => samples[start + i * step] ?? 0);
}

const STYLES = {
  bars(ctx, { levels, width, mid, waveH }) {
    const slot = width / levels.length;
    levels.forEach((l, i) => {
      const h = Math.max(4, l * waveH);
      ctx.fillRect(i * slot + slot * 0.15, mid - h / 2, slot * 0.7, h);
    });
  },
  classic(ctx, { fine, mid, waveH }) {
    fine.forEach((l, i) => {
      const h = Math.max(2, l * waveH);
      ctx.fillRect(i * 3, mid - h / 2, 2, h);
    });
  },
  skyline(ctx, { levels, width, mid, waveH }) {
    const slot = width / levels.length, base = mid + waveH / 2;
    levels.forEach((l, i) => {
      const h = Math.max(4, l * waveH);
      ctx.fillRect(i * slot + slot * 0.15, base - h, slot * 0.7, h);
    });
  },
  led(ctx, { levels, width, mid, waveH }) {
    const slot = width / levels.length, cell = waveH / 12;
    levels.forEach((l, i) => {
      const lit = Math.max(1, Math.round(l * 12));
      for (let r = 0; r < lit; r++) {
        ctx.fillRect(i * slot + slot * 0.15, mid + waveH / 2 - (r + 1) * cell, slot * 0.7, cell * 0.7);
      }
    });
  },
  line(ctx, { signed, width, mid, waveH, fill }) {
    ctx.strokeStyle = fill;
    ctx.lineWidth = Math.max(3, waveH / 30);
    ctx.lineJoin = 'round';
    ctx.beginPath();
    signed.forEach((v, i) => {
      const x = (i / (signed.length - 1)) * width;
      const y = mid - Math.sign(v) * Math.sqrt(Math.abs(v)) * waveH * 0.5;
      i ? ctx.lineTo(x, y) : ctx.moveTo(x, y);
    });
    ctx.stroke();
  },
  peaks(ctx, { signed, width, mid, waveH }) {
    signed.forEach((v, i) => {
      const x = (i / signed.length) * width;
      const h = Math.sqrt(Math.abs(v)) * waveH * 0.5;
      ctx.fillRect(x, v >= 0 ? mid - h : mid, Math.max(2, width / signed.length - 1), h);
    });
  },
};

/** Draws the wave for time [t] onto the frame. */
export function drawWave(ctx, { samples, sampleRate, t, fps, width, height, style, theme }) {
  const waveH = Math.round(height * 0.18);
  const mid = height - Math.round(height * 0.05) - waveH / 2;
  const fill = waveFill(ctx, theme, width);
  const d = { width, mid, waveH, fill };
  if (['bars', 'skyline', 'led'].includes(style)) d.levels = slices(samples, sampleRate, t, fps, 48);
  else if (style === 'classic') d.fine = slices(samples, sampleRate, t, fps, Math.round(width / 3));
  else d.signed = points(samples, sampleRate, t, fps, 240);
  ctx.save();
  ctx.fillStyle = fill;
  ctx.globalAlpha = 0.92;
  (STYLES[style] ?? STYLES.bars)(ctx, d);
  ctx.restore();
}
