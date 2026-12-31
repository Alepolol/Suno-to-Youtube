import { buildJob } from '../app/job.js';
import { drawFrame } from '../render/draw-frame.js';
import { loadFont } from '../render/lyric-styles.js';
import { makeDemoSong, drawDemoCover, DEMO_LYRICS, DEMO_SECONDS } from '../demo/demo.js';
import { icon } from './icons.js';

// The demo at the top of the page: press play and see (and hear) what
// OptiRender makes, before picking anything. Uses the same drawing code as
// the real video, with a built-in beat and picture.

const $ = (id) => document.getElementById(id);
const RATE = 48000;
const CHOICES = {
  title: 'Midnight Drive - OptiRender',
  shape: 'landscape', fit: 'blur', wave: true, waveStyle: 'bars', theme: 'suno', titleCard: true, zoom: false,
  beat: 'both', lyrics: DEMO_LYRICS, lyricText: '', lyricFont: 'bold', lyricEffect: 'glow', lyricMotion: 'karaoke', lyricPosition: 'top',
};

let job = null;
let ctxAudio = null;
let source = null;
let startedAt = 0;
let raf = 0;

function makeJob() {
  if (job) return job;
  const samples = makeDemoSong(RATE);
  const audio = { duration: DEMO_SECONDS, sampleRate: RATE, length: samples.length, numberOfChannels: 1, getChannelData: () => samples };
  job = buildJob({ covers: [drawDemoCover()], audio, songFile: null, choices: CHOICES });
  return job;
}

function draw(t) {
  const j = makeJob();
  const canvas = $('demoCanvas');
  const scale = Math.min(1, 960 / j.width);
  const w = Math.round(j.width * scale), h = Math.round(j.height * scale);
  if (canvas.width !== w) { canvas.width = w; canvas.height = h; }
  const ctx = canvas.getContext('2d');
  ctx.save();
  ctx.scale(scale, scale);
  drawFrame(ctx, j, t);
  ctx.restore();
}

const now = () => (ctxAudio.currentTime - startedAt) % DEMO_SECONDS;

function loop() {
  draw(now());
  raf = requestAnimationFrame(loop);
}

function stop() {
  source?.stop();
  source = null;
  cancelAnimationFrame(raf);
  $('demoPlay').innerHTML = icon('play');
  $('demoPlay').classList.remove('playing');
}

async function play() {
  const j = makeJob();
  ctxAudio ??= new AudioContext();
  await ctxAudio.resume();
  const buf = ctxAudio.createBuffer(1, j.audio.length, RATE);
  buf.copyToChannel(j.audio.getChannelData(0), 0);
  source = ctxAudio.createBufferSource();
  source.buffer = buf;
  source.loop = true;
  source.connect(ctxAudio.destination);
  startedAt = ctxAudio.currentTime;
  source.start();
  $('demoPlay').innerHTML = icon('pause');
  $('demoPlay').classList.add('playing');
  loop();
}

export function setupDemo() {
  $('demoPlay').innerHTML = icon('play');
  $('demoPlay').addEventListener('click', () => (source ? stop() : play().catch(stop)));
  // A still from the drop, with the lyric showing, until play is pressed.
  loadFont(CHOICES.lyricFont).then(() => { if (!source) draw(8.25); });
  draw(8.25);
}

/** Pauses the demo (when the user's own preview starts). */
export const stopDemo = () => source && stop();
