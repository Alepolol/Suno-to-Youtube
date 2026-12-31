// Draws the picture for time [t]. One picture: it stays the whole song.
// Several (Pro slideshow): each shows for an equal share of the song and
// fades into the next over 1 second, like the Android app's crossfade.

const FADE = 1;

function drawOne(ctx, img, job, t) {
  const { width, height } = job;
  if (!job.zoom) return ctx.drawImage(img, 0, 0);
  // Slow "breathing" zoom: 5% to 10% bigger, one cycle every 16 seconds.
  const s = 1.05 + 0.05 * Math.sin((2 * Math.PI * t) / 16);
  const w = width * s, h = height * s;
  ctx.drawImage(img, (width - w) / 2, (height - h) / 2, w, h);
}

export function drawSlides(ctx, job, t) {
  const pics = job.framedList;
  if (pics.length === 1) return drawOne(ctx, pics[0], job, t);
  const share = (job.audio?.duration ?? 60) / pics.length;
  const k = Math.min(pics.length - 1, Math.floor(t / share));
  const into = t - k * share;
  if (k > 0 && into < FADE) {
    drawOne(ctx, pics[k - 1], job, t);
    ctx.save();
    ctx.globalAlpha = into / FADE;
    drawOne(ctx, pics[k], job, t);
    ctx.restore();
  } else {
    drawOne(ctx, pics[k], job, t);
  }
}
