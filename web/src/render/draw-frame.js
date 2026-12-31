import { drawWave } from './wave.js';
import { drawTitle } from './title.js';

// Draws ONE video frame at time [t]. Used by both the live preview and
// the real render, so what you see is what you get.

export function drawFrame(ctx, job, t) {
  const { framed, width, height } = job;
  if (job.zoom) {
    // Slow "breathing" zoom: 5% to 10% bigger, one cycle every 16 seconds.
    const s = 1.05 + 0.05 * Math.sin((2 * Math.PI * t) / 16);
    const w = width * s, h = height * s;
    ctx.drawImage(framed, (width - w) / 2, (height - h) / 2, w, h);
  } else {
    ctx.drawImage(framed, 0, 0);
  }
  if (job.wave && job.samples) {
    drawWave(ctx, { ...job, t, style: job.waveStyle });
  }
  if (job.titleCard) drawTitle(ctx, { title: job.title, width, height, t });
}
