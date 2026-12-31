import { fillOptions, readChoices } from './ui/options.js';
import { showPreview } from './ui/preview.js';
import { showProgress } from './ui/progress.js';
import { setupProPanel } from './ui/pro-panel.js';
import { loadImages, decodeSong, titleFromFile, buildJob, MAX_PHOTOS } from './app/job.js';
import { makeVideo, RenderCancelled } from './render/make-video.js';
import { videosLeftToday, countOneVideo, FREE_PER_DAY } from './app/daily-limit.js';
import { proFeaturesUsed } from './app/pro-rules.js';
import { refreshPro, finishPayment } from './app/pro-state.js';
import { canShareVideo, shareVideo, downloadVideo, safeName } from './app/share.js';
import { keepScreenOn, letScreenSleep } from './app/wake-lock.js';
import { browserProblem } from './app/support.js';

// Wires the page together: pick files, preview, Pro, make, share.

const $ = (id) => document.getElementById(id);
const el = Object.fromEntries([
  'problem', 'song', 'songLabel', 'title', 'cover', 'coverLabel', 'shape', 'fit', 'wave', 'waveStyle', 'theme',
  'titleCard', 'zoom', 'preview', 'make', 'left', 'progressBox', 'bar', 'progressText', 'stop',
  'done', 'result', 'share', 'download',
  'proCard', 'proOff', 'proOn', 'plans', 'email', 'buy', 'keyInput', 'useKey', 'proLine', 'proKey', 'copyKey',
  'cancelPro', 'proMsg',
].map((id) => [id, $(id)]));

const state = { covers: [], audio: null, songFile: null, blob: null, abort: null, pro: { pro: false } };

function say(problem) {
  el.problem.hidden = !problem;
  el.problem.textContent = problem || '';
}

function refreshLeft() {
  const left = state.pro.pro ? Infinity : videosLeftToday();
  el.left.textContent = state.pro.pro ? 'Pro: unlimited videos.' : `Free: ${left} of ${FREE_PER_DAY} videos left today.`;
  el.make.disabled = !(state.covers.length && state.audio) || left === 0;
}

function refreshPreview() {
  if (!state.covers.length) return;
  showPreview(el.preview, buildJob({ covers: state.covers, audio: state.audio, choices: readChoices(el) }));
}

const panel = setupProPanel(el, (status) => {
  state.pro = status;
  panel.show(status);
  refreshLeft();
});

el.song.addEventListener('change', async () => {
  const file = el.song.files[0];
  if (!file) return;
  el.songLabel.textContent = `Reading ${file.name}...`;
  try {
    state.audio = await decodeSong(file);
    state.songFile = file;
    const mins = Math.floor(state.audio.duration / 60);
    const secs = String(Math.round(state.audio.duration % 60)).padStart(2, '0');
    el.songLabel.textContent = `${file.name} (${mins}:${secs})`;
    if (!el.title.value) el.title.value = titleFromFile(file.name);
    say(null);
  } catch {
    state.audio = null;
    el.songLabel.textContent = 'Pick an MP3, WAV or M4A';
    say('That song file could not be read. Try an MP3, WAV or M4A.');
  }
  refreshLeft();
  refreshPreview();
});

el.cover.addEventListener('change', async () => {
  const files = [...el.cover.files];
  if (!files.length) return;
  try {
    state.covers = await loadImages(files);
    el.coverLabel.textContent = files.length === 1 ? files[0].name : `${state.covers.length} photos (slideshow)`;
    say(files.length > MAX_PHOTOS ? `Only the first ${MAX_PHOTOS} photos are used.` : null);
  } catch {
    state.covers = [];
    say('A picture could not be read. Try JPG or PNG files.');
  }
  refreshLeft();
  refreshPreview();
});

for (const id of ['shape', 'fit', 'wave', 'waveStyle', 'theme', 'titleCard', 'zoom']) {
  el[id].addEventListener('change', refreshPreview);
}
el.title.addEventListener('input', refreshPreview);

el.make.addEventListener('click', async () => {
  const choices = readChoices(el);
  const needsPro = proFeaturesUsed(choices, state.covers.length);
  if (needsPro.length && !state.pro.pro) {
    say(`${needsPro.join(', ')} ${needsPro.length > 1 ? 'are' : 'is a'} Pro ${needsPro.length > 1 ? 'features' : 'feature'}. Get Pro below, or switch back to one picture, Bars or Classic, and White.`);
    el.proCard.scrollIntoView({ behavior: 'smooth' });
    return;
  }
  const job = buildJob({ covers: state.covers, audio: state.audio, songFile: state.songFile, choices });
  state.abort = new AbortController();
  el.make.disabled = true;
  el.done.hidden = true;
  el.progressBox.hidden = false;
  const started = performance.now();
  await keepScreenOn();
  try {
    state.blob = await makeVideo(job, {
      signal: state.abort.signal,
      onProgress: (f) => showProgress(el, f, started),
    });
    if (!state.pro.pro) countOneVideo();
    el.result.src = URL.createObjectURL(state.blob);
    el.done.hidden = false;
    say(null);
  } catch (e) {
    if (!(e instanceof RenderCancelled)) say(`The video could not be made: ${e.message}`);
  } finally {
    el.progressBox.hidden = true;
    await letScreenSleep();
    refreshLeft();
  }
});

el.stop.addEventListener('click', () => state.abort?.abort());

el.share.addEventListener('click', async () => {
  const file = new File([state.blob], safeName(el.title.value), { type: 'video/mp4' });
  if (canShareVideo(file)) {
    try {
      await shareVideo(file);
    } catch {} // closed the share sheet
  } else {
    downloadVideo(state.blob, file.name);
  }
});
el.download.addEventListener('click', () => downloadVideo(state.blob, safeName(el.title.value)));

/** Coming back from CHIP: ?paid=<order>, ?payment=failed or cancelled. */
async function handleReturn() {
  const q = new URLSearchParams(location.search);
  history.replaceState(null, '', location.pathname);
  if (q.get('payment') === 'failed') panel.msg('The payment did not go through. You have not been charged.');
  if (q.get('payment') === 'cancelled') panel.msg('Payment cancelled.');
  const order = q.get('paid');
  if (!order) return null;
  el.proCard.scrollIntoView();
  panel.msg('Confirming your payment...');
  const r = await finishPayment(order);
  panel.msg(r.error || 'Thank you! Pro is on. Save your Pro key below.');
  return r.error ? null : r;
}

async function start() {
  fillOptions(el);
  say(browserProblem());
  state.pro = (await handleReturn()) ?? (await refreshPro());
  panel.show(state.pro);
  refreshLeft();
}
start();
