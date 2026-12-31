// The video shapes and fit styles, same as the Android app
// (lib/models/frame_options.dart). Width/height null = follow the photo.
export const SHAPES = {
  original: { label: 'Same as photo', width: null, height: null },
  landscape: { label: '16:9 (YouTube)', width: 1920, height: 1080 },
  portrait: { label: '9:16 (Shorts, TikTok)', width: 1080, height: 1920 },
  square: { label: '1:1 (Square)', width: 1080, height: 1080 },
  fourFive: { label: '4:5 (Instagram)', width: 1080, height: 1350 },
};

export const FITS = {
  blur: 'Blur fill',
  black: 'Black bars',
  crop: 'Zoom to fill',
};

const even = (n) => Math.max(2, Math.round(n / 2) * 2);

/** The final frame size for a picture of [imgW] x [imgH] in [shapeKey]. */
export function frameSize(shapeKey, imgW, imgH) {
  const s = SHAPES[shapeKey];
  if (s.width) return { width: s.width, height: s.height };
  // "Same as photo": the long side becomes 1920, the other follows.
  if (imgW >= imgH) return { width: 1920, height: even((1920 * imgH) / imgW) };
  return { width: even((1920 * imgW) / imgH), height: 1920 };
}
