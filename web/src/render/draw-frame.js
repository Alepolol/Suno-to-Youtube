import { drawSlides } from './slides.js';
import { drawWave } from './wave.js';
import { drawTitle } from './title.js';
import { THEMES } from './themes.js';
import { drawLyrics } from './lyric-draw.js';
import { beatFx } from './beat-fx.js';

// Draws ONE video frame at time [t]. Used by both the live preview and
// the real render, so what you see is what you get.

export function drawFrame(ctx, job, t) {
  const fx = job.beat && job.beats ? beatFx(job.beats, job.beat, t) : null;
  if (fx && (fx.scale !== 1 || fx.dx || fx.dy)) {
    const { width: w, height: h } = job;
    ctx.save();
    ctx.translate(w / 2 + fx.dx * w, h / 2 + fx.dy * h);
    ctx.scale(fx.scale, fx.scale);
    ctx.translate(-w / 2, -h / 2);
    drawSlides(ctx, job, t);
    ctx.restore();
  } else {
    drawSlides(ctx, job, t);
  }
  if (fx?.flash > 0.01) {
    ctx.save();
    ctx.globalAlpha = fx.flash;
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, job.width, job.height);
    ctx.restore();
  }
  if (job.wave && job.samples) drawWave(ctx, { ...job, t, style: job.waveStyle });
  if (job.lyrics?.length) drawLyrics(ctx, job, t);
  if (job.titleCard) {
    const accent = (THEMES[job.theme] ?? THEMES.white).accent;
    drawTitle(ctx, { title: job.title, width: job.width, height: job.height, t, accent });
  }
}
