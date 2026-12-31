import { frameSize } from './shapes.js';

// Places the cover inside the frame ONCE (blur, bars or zoom, plus the
// optional shade). Every video frame then just copies this picture,
// so the slow blur never runs per frame. Mirrors frame_filter.dart.

function makeCanvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}

/** Where to draw an image so it covers (fill) or fits inside (contain) a box. */
function place(imgW, imgH, boxW, boxH, mode) {
  const scale = mode === 'cover'
    ? Math.max(boxW / imgW, boxH / imgH)
    : Math.min(boxW / imgW, boxH / imgH);
  const w = imgW * scale, h = imgH * scale;
  return { x: (boxW - w) / 2, y: (boxH - h) / 2, w, h };
}

/**
 * A blurred copy that fills the frame. Done by shrinking the picture to a
 * tiny size and stretching it back up: works in every browser (Safari has
 * no canvas blur filter) and is very fast.
 */
function blurredCover(img, w, h) {
  const out = makeCanvas(w, h);
  const small = makeCanvas(Math.max(8, Math.round(w / 32)), Math.max(8, Math.round(h / 32)));
  const sctx = small.getContext('2d');
  sctx.imageSmoothingQuality = 'high';
  const p = place(img.width, img.height, small.width, small.height, 'cover');
  sctx.drawImage(img, p.x, p.y, p.w, p.h);
  const ctx = out.getContext('2d');
  ctx.imageSmoothingEnabled = true;
  ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(small, 0, 0, w, h);
  // Slightly darker, so the sharp cover in front stands out.
  ctx.fillStyle = 'rgba(0,0,0,0.25)';
  ctx.fillRect(0, 0, w, h);
  return out;
}

/** Darkens the bottom of the frame so the wave stays readable. */
function shadeBottom(ctx, w, h) {
  const g = ctx.createLinearGradient(0, h * 0.55, 0, h);
  g.addColorStop(0, 'rgba(0,0,0,0)');
  g.addColorStop(1, 'rgba(0,0,0,0.65)');
  ctx.fillStyle = g;
  ctx.fillRect(0, h * 0.55, w, h * 0.45);
}

/**
 * @param {ImageBitmap|HTMLImageElement} img the cover
 * @returns {HTMLCanvasElement} the framed picture at the final video size
 */
export function frameCover(img, { shape, fit, shade, size }) {
  // [size] forces the frame size: slideshow photos all match the first one.
  const { width: w, height: h } = size ?? frameSize(shape, img.width, img.height);
  const out = makeCanvas(w, h);
  const ctx = out.getContext('2d');
  ctx.imageSmoothingQuality = 'high';
  ctx.fillStyle = '#000';
  ctx.fillRect(0, 0, w, h);

  if (fit === 'crop') {
    const p = place(img.width, img.height, w, h, 'cover');
    ctx.drawImage(img, p.x, p.y, p.w, p.h);
  } else {
    if (fit === 'blur') ctx.drawImage(blurredCover(img, w, h), 0, 0);
    const p = place(img.width, img.height, w, h, 'contain');
    ctx.drawImage(img, p.x, p.y, p.w, p.h);
  }
  if (shade) shadeBottom(ctx, w, h);
  return out;
}
