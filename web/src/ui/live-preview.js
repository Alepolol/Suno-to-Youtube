import { state } from '../app/state.js';
import { buildJob } from '../app/job.js';
import { drawFrame } from '../render/draw-frame.js';
import { icon } from './icons.js';

// The live preview pinned on top of Extras (like live_preview.dart), but it
// can also play: the song plays and the wave, zoom, fades and title card
// move exactly as they will in the video.

const $ = (id) => document.getElementById(id);
const audioEl = new Audio();
let audioFor = null;
let raf = 0;

function job() {
  return buildJob({ covers: state.covers, audio: state.audio, songFile: state.songFile, choices: state.choices });
}

function draw(t) {
  if (!state.covers.length) return;
  const canvas = $('livePreview');
  const j = job();
  const scale = Math.min(1, 720 / Math.max(j.width, j.height));
  const w = Math.round(j.width * scale), h = Math.round(j.height * scale);
  if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
  const ctx = canvas.getContext('2d');
  ctx.save();
  ctx.scale(scale, scale);
  drawFrame(ctx, j, t);
  ctx.restore();
}

function loop() {
  draw(audioEl.currentTime);
  raf = requestAnimationFrame(loop);
}

function showButton() {
  $('livePlay').innerHTML = icon(audioEl.paused ? 'play' : 'pause');
}

export function stopPreview() {
  audioEl.pause();
  cancelAnimationFrame(raf);
  showButton();
}

/** Redraws the still frame (2 s in, so the title card shows) or the playing one. */
export function renderLive() {
  if (state.songFile && audioFor !== state.songFile) {
    if (audioEl.src) URL.revokeObjectURL(audioEl.src);
    audioEl.src = URL.createObjectURL(state.songFile);
    audioFor = state.songFile;
  }
  if (audioEl.paused) draw(audioEl.currentTime || 2);
  $('liveHint').textContent = state.audio
    ? 'Your video, live. Tap play to hear it with the wave.'
    : 'Your video, live. Switch things on below to see them.';
}

export function setupLive() {
  $('livePlay').addEventListener('click', async () => {
    if (audioEl.paused) {
      try {
        await audioEl.play();
        loop();
      } catch {} // the browser blocked sound: stays paused
    } else {
      stopPreview();
    }
    showButton();
  });
  audioEl.addEventListener('ended', stopPreview);
  showButton();
}
