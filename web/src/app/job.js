import { frameCover } from '../render/frame.js';
import { decodeSong, monoSamples } from '../render/audio.js';

// Turns the user's choices into a ready-to-render "job": the framed cover,
// the decoded song and the wave samples. Mirrors render_job.dart.

/** Loads the picture file as something a canvas can draw. */
export async function loadImage(file) {
  return createImageBitmap(file);
}

/** Song name from a file name: "my_song (1).mp3" becomes "my song". */
export function titleFromFile(name) {
  return name.replace(/\.[^.]+$/, '').replace(/[_]+/g, ' ').replace(/\s*\(\d+\)\s*$/, '').trim();
}

export function buildJob({ cover, audio, songFile, choices }) {
  const framed = frameCover(cover, { shape: choices.shape, fit: choices.fit, shade: choices.wave });
  return {
    ...choices,
    framed,
    width: framed.width,
    height: framed.height,
    fps: 30,
    audio,
    songFile,
    samples: audio ? monoSamples(audio) : null,
    sampleRate: audio?.sampleRate ?? 48000,
  };
}

export { decodeSong };
