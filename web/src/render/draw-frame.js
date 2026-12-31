import { drawSlides } from './slides.js';
import { drawWave } from './wave.js';
import { drawTitle } from './title.js';

// Draws ONE video frame at time [t]. Used by both the live preview and
// the real render, so what you see is what you get.

export function drawFrame(ctx, job, t) {
  drawSlides(ctx, job, t);
  if (job.wave && job.samples) drawWave(ctx, { ...job, t, style: job.waveStyle });
  if (job.titleCard) drawTitle(ctx, { title: job.title, width: job.width, height: job.height, t });
}
