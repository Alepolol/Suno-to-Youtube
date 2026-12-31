import { getFirstEncodableVideoCodec, Quality } from 'mediabunny';
import { videoBitrate } from './bitrate.js';

// Phones encode video with their own chip, and many refuse anything bigger
// than a 1080p picture (for example a 1920x1920 square). So we try the
// full size first, then step down, keeping the shape, until the browser
// says yes. Like the Android app's encoder check, but for the web.

const LONG_SIDES = [1920, 1600, 1440, 1280, 1080, 960, 720];
const even = (n) => Math.max(2, Math.round(n / 2) * 2);

/** All sizes to try for a [width] x [height] frame, biggest first. */
export function sizesToTry(width, height) {
  const long = Math.max(width, height);
  const out = [{ width, height }];
  for (const side of LONG_SIDES) {
    if (side >= long) continue;
    const s = side / long;
    out.push({ width: even(width * s), height: even(height * s) });
  }
  return out;
}

/**
 * The biggest size this browser can encode, and the codec to use.
 * H.264 first (plays everywhere, YouTube's favourite), then VP9 and AV1.
 */
export async function pickEncoding(width, height, moving) {
  for (const codecs of [['avc'], ['vp9', 'av1']]) {
    for (const size of sizesToTry(width, height)) {
      const bitrate = videoBitrate({ ...size, moving });
      const codec = await getFirstEncodableVideoCodec(codecs, { ...size, bitrate: new Quality(bitrate) });
      if (codec) return { ...size, codec, bitrate };
    }
  }
  return null;
}
