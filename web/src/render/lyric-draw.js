import { FONTS, fontCss } from './lyric-styles.js';
import { THEMES } from './themes.js';
import { lyricBand, LYRIC_MARGIN } from './lyric-band.js';
import { planMotion, stateAt } from './lyric-motion.js';

// Draws the lyric line that is being sung at time [t], in the chosen
// style. A port of the Android app's lyric_frame_painter.dart, so the
// preview and the video look like the app's.

const plans = new Map();
function planFor(motion, line) {
  const key = `${motion}|${line.start}|${line.end}|${line.text}`;
  if (!plans.has(key)) {
    if (plans.size > 400) plans.clear();
    plans.set(key, planMotion(motion, line.text, line.end - line.start));
  }
  return plans.get(key);
}

/** Word by word: the 1 or 2 longest words (5+ letters) are drawn bigger. */
export function emphasisWords(words) {
  const letters = (w) => w.replace(/[^\p{L}]/gu, '').length;
  const ranked = words.map((_, i) => i).sort((a, b) => letters(words[b]) - letters(words[a]));
  return new Set(ranked.filter((i) => letters(words[i]) >= 5).slice(0, words.length > 6 ? 2 : 1));
}

const luminance = (hex) => {
  const n = parseInt(hex.slice(1), 16);
  const c = [n >> 16, (n >> 8) & 255, n & 255].map((v) => {
    v /= 255;
    return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
};
const withAlpha = (hex, a) => hex + Math.round(a * 255).toString(16).padStart(2, '0');

/** Splits the line into words, each with its size, colour and how much shows. */
function pieces(text, job, s, fs, theme) {
  const font = FONTS[job.lyricFont] ?? FONTS.clean;
  const words = (font.upper ? text.trim().toUpperCase() : text.trim()).split(' ');
  const big = job.lyricMotion === 'kinetic' ? emphasisWords(words) : new Set();
  let charsLeft = s.chars ?? Infinity;
  return words.map((w, i) => {
    const word = i < words.length - 1 ? `${w} ` : w;
    const sung = s.sungWords == null || i < s.sungWords;
    const shown = s.shownWords == null || i < s.shownWords;
    const visible = shown ? word.slice(0, Math.max(0, Math.min(word.length, charsLeft))) : '';
    charsLeft -= word.length;
    let colour = s.sungWords == null ? theme.text : sung ? theme.accent : withAlpha(theme.text, 0.55);
    if (big.has(i)) colour = theme.accent;
    const fresh = s.shownWords != null && i === s.shownWords - 1 && (s.freshAlpha ?? 1) < 1;
    return { word, visible, size: big.has(i) ? fs * 1.3 : fs, colour, sung, alpha: fresh ? s.freshAlpha : 1 };
  });
}

/** Wraps words into at most 3 centred lines no wider than 86% of the frame. */
function layout(ctx, list, job, maxWidth) {
  for (const p of list) {
    ctx.font = fontCss(job.lyricFont, p.size);
    p.width = ctx.measureText(p.word).width;
    p.trimWidth = ctx.measureText(p.word.trimEnd()).width;
  }
  const rows = [];
  let row = [];
  let w = 0;
  for (const p of list) {
    if (row.length && w + p.trimWidth > maxWidth) {
      rows.push(row);
      row = [];
      w = 0;
    }
    row.push(p);
    w += p.width;
  }
  if (row.length) rows.push(row);
  if (rows.length > 3) {
    rows.length = 3;
    const last = rows[2][rows[2].length - 1];
    last.word = last.word.trimEnd() + '…';
    last.visible = last.visible ? last.visible.trimEnd() + '…' : '';
  }
  return rows.map((r) => {
    const width = r.reduce((a, p, k) => a + (k === r.length - 1 ? p.trimWidth : p.width), 0);
    const height = Math.max(...r.map((p) => p.size)) * 1.2;
    return { pieces: r, width, height };
  });
}

const blur = (r) => r * 1.15; // Flutter blur radius to canvas shadowBlur

function shadowsFor(effect, fs, theme, darkText, p) {
  if (effect === 'shadow') {
    const c = darkText ? '#ffffff' : '#000000';
    return [
      [withAlpha(c, 0.55), fs * 0.45, 0],
      [withAlpha(c, 0.85), fs * 0.12, fs * 0.03],
    ];
  }
  if (effect === 'glow') {
    return [
      ['#00000099', fs * 0.9, 0],
      [withAlpha(theme.accent, 0.8), fs * 0.6, 0],
      [theme.accent, fs * 0.3, 0],
      [theme.accent, fs * 0.12, 0],
    ];
  }
  if (effect === 'gradient' && p.sung) {
    return [
      ['#00000088', fs * 0.45, 0],
      ['#000000cc', fs * 0.12, fs * 0.03],
    ];
  }
  return [];
}

export function drawLyrics(ctx, job, t) {
  const line = job.lyrics?.find((l) => t >= l.start && t < l.end);
  if (!line) return;
  const s = stateAt(planFor(job.lyricMotion, line), t - line.start);
  const theme = THEMES[job.theme] ?? THEMES.white;
  const darkText = luminance(theme.text) < 0.4;
  const font = FONTS[job.lyricFont] ?? FONTS.clean;
  const { width, height } = job;
  const fs = Math.min(width, height) * 0.06 * font.scale;
  const rows = layout(ctx, pieces(line.text, job, s, fs, theme), job, width * 0.86);
  const textH = rows.reduce((a, r) => a + r.height, 0);
  const textW = Math.max(...rows.map((r) => r.width));

  const band = lyricBand(height, { aboveWaveform: job.wave, position: job.lyricPosition });
  const margin = height * LYRIC_MARGIN;
  const inBand = job.lyricPosition === 'top' ? margin : job.lyricPosition === 'middle' ? (band.height - textH) / 2 : band.height - margin - textH;
  const top = band.top + inBand + (s.dy ?? 0) * fs;
  const left = (width - textW) / 2;

  ctx.save();
  ctx.globalAlpha = s.alpha ?? 1;
  const scale = s.scale ?? 1;
  if (scale !== 1) {
    const cx = width / 2;
    const cy = top + textH / 2;
    ctx.translate(cx, cy);
    ctx.scale(scale, scale);
    ctx.translate(-cx, -cy);
  }

  if (job.lyricEffect === 'box') {
    const pad = fs * 0.35;
    ctx.fillStyle = darkText ? '#ffffffe6' : '#00000099';
    ctx.beginPath();
    ctx.roundRect(left - pad, top - pad * 0.6, textW + pad * 2, textH + pad * 1.2, fs * 0.3);
    ctx.fill();
  }

  ctx.textBaseline = 'middle';
  ctx.textAlign = 'left';
  ctx.lineJoin = 'round';
  // Each piece: outline first, then its shadows/glows, then the letters.
  let y = top;
  for (const r of rows) {
    let x = (width - r.width) / 2;
    const mid = y + r.height / 2;
    for (const p of r.pieces) {
      if (p.visible) {
        ctx.font = fontCss(job.lyricFont, p.size);
        const base = s.alpha ?? 1;
        ctx.globalAlpha = base * p.alpha;
        if (job.lyricEffect === 'outline') {
          ctx.strokeStyle = darkText ? '#ffffff' : '#000000';
          ctx.lineWidth = fs * 0.14;
          ctx.strokeText(p.visible, x, mid);
        }
        let fill = p.colour;
        if (job.lyricEffect === 'gradient' && p.sung) {
          const g = ctx.createLinearGradient(0, mid - p.size * 0.6, 0, mid + p.size * 0.6);
          g.addColorStop(0, theme.text);
          g.addColorStop(1, theme.accent);
          fill = g;
        }
        ctx.fillStyle = fill;
        for (const [colour, r2, oy] of shadowsFor(job.lyricEffect, fs, theme, darkText, p)) {
          ctx.shadowColor = colour;
          ctx.shadowBlur = blur(r2);
          ctx.shadowOffsetY = oy;
          ctx.fillText(p.visible, x, mid);
        }
        ctx.shadowColor = 'transparent';
        ctx.shadowBlur = 0;
        ctx.shadowOffsetY = 0;
        ctx.fillText(p.visible, x, mid);
      }
      x += p.width;
    }
    y += r.height;
  }
  ctx.restore();
}
