import { drawFrame } from '../render/draw-frame.js';

// Shows one frame of the video (2 seconds in, so the title card and the
// wave are both visible) at a small size, so changes feel instant.
export function showPreview(canvas, job) {
  const scale = Math.min(1, 720 / Math.max(job.width, job.height));
  canvas.width = Math.round(job.width * scale);
  canvas.height = Math.round(job.height * scale);
  const ctx = canvas.getContext('2d');
  ctx.save();
  ctx.scale(scale, scale);
  drawFrame(ctx, job, 2);
  ctx.restore();
}
