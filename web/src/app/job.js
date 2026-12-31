import { frameCover } from '../render/frame.js';
import { decodeSong, monoSamples } from '../render/audio.js';
import { findBeats } from '../render/beats.js';

// Turns the user's choices into a ready-to-draw "job": the framed
// picture(s), the decoded song and the wave samples. Mirrors render_job.dart.
// Framing (with its blur) is cached, so the live preview stays smooth.

export const MAX_PHOTOS = 10;

/** Loads picture files as things a canvas can draw (up to 10). */
export async function loadImages(files) {
  return Promise.all([...files].slice(0, MAX_PHOTOS).map((f) => createImageBitmap(f)));
}

/** Song name from a file name: "my_song (1).mp3" becomes "my song". */
export function titleFromFile(name) {
  return name.replace(/\.[^.]+$/, '').replace(/[_]+/g, ' ').replace(/\s*\(\d+\)\s*$/, '').trim();
}

const sampleCache = new WeakMap();
function samplesOf(audio) {
  if (!audio) return null;
  if (!sampleCache.has(audio)) sampleCache.set(audio, monoSamples(audio));
  return sampleCache.get(audio);
}

const beatCache = new WeakMap();
function beatsOf(samples, sampleRate) {
  if (!samples) return null;
  if (!beatCache.has(samples)) beatCache.set(samples, findBeats(samples, sampleRate));
  return beatCache.get(samples);
}

let framedCache = { key: null, list: null };
function framedFor(covers, opts) {
  const key = [covers.length, ...covers, opts.shape, opts.fit, opts.shade].join('|');
  if (framedCache.key === key && framedCache.covers === covers) return framedCache.list;
  const first = frameCover(covers[0], opts);
  const size = { width: first.width, height: first.height };
  const list = [first, ...covers.slice(1).map((c) => frameCover(c, { ...opts, size }))];
  framedCache = { key, covers, list };
  return list;
}

export function buildJob({ covers, audio, songFile, choices }) {
  const framedList = framedFor(covers, { shape: choices.shape, fit: choices.fit, shade: choices.wave });
  return {
    ...choices,
    framedList,
    width: framedList[0].width,
    height: framedList[0].height,
    fps: 30,
    audio,
    songFile,
    samples: samplesOf(audio),
    sampleRate: audio?.sampleRate ?? 48000,
    // Beats are only worked out once someone turns a beat effect on.
    beats: choices.beat ? beatsOf(samplesOf(audio), audio?.sampleRate ?? 48000) : null,
  };
}

export { decodeSong };
