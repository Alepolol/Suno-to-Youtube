import { frameCover } from '../render/frame.js';
import { decodeSong, monoSamples } from '../render/audio.js';

// Turns the user's choices into a ready-to-render "job": the framed
// picture(s), the decoded song and the wave samples. Mirrors render_job.dart.

export const MAX_PHOTOS = 10;

/** Loads picture files as things a canvas can draw (up to 10). */
export async function loadImages(files) {
  return Promise.all([...files].slice(0, MAX_PHOTOS).map((f) => createImageBitmap(f)));
}

/** Song name from a file name: "my_song (1).mp3" becomes "my song". */
export function titleFromFile(name) {
  return name.replace(/\.[^.]+$/, '').replace(/[_]+/g, ' ').replace(/\s*\(\d+\)\s*$/, '').trim();
}

export function buildJob({ covers, audio, songFile, choices }) {
  const opts = { shape: choices.shape, fit: choices.fit, shade: choices.wave };
  // The first picture decides the frame size for the rest.
  const first = frameCover(covers[0], opts);
  const size = { width: first.width, height: first.height };
  const framedList = [first, ...covers.slice(1).map((c) => frameCover(c, { ...opts, size }))];
  return {
    ...choices,
    framedList,
    width: size.width,
    height: size.height,
    fps: 30,
    audio,
    songFile,
    samples: audio ? monoSamples(audio) : null,
    sampleRate: audio?.sampleRate ?? 48000,
  };
}

export { decodeSong };
