import { fillOptions, readChoices } from './ui/options.js';
import { showPreview } from './ui/preview.js';
import { showProgress } from './ui/progress.js';
import { loadImage, decodeSong, titleFromFile, buildJob } from './app/job.js';
import { makeVideo, RenderCancelled } from './render/make-video.js';
import { videosLeftToday, countOneVideo, FREE_PER_DAY } from './app/daily-limit.js';
import { canShareVideo, shareVideo, downloadVideo, safeName } from './app/share.js';
import { keepScreenOn, letScreenSleep } from './app/wake-lock.js';
import { browserProblem } from './app/support.js';

// Wires the page together: pick files, preview, make, share.

const $ = (id) => document.getElementById(id);
const el = Object.fromEntries([
  'problem', 'song', 'songLabel', 'title', 'cover', 'coverLabel', 'shape', 'fit', 'wave', 'waveStyle',
  'titleCard', 'zoom', 'preview', 'make', 'left', 'progressBox', 'bar', 'progressText', 'stop',
  'done', 'result', 'share', 'download',
].map((id) => [id, $(id)]));

const state = { cover: null, audio: null, songFile: null, blob: null, abort: null };

function say(problem) {
  el.problem.hidden = !problem;
  el.problem.textContent = problem || '';
}

function refreshLeft() {
  const left = videosLeftToday();
  el.left.textContent = `Free: ${left} of ${FREE_PER_DAY} videos left today.`;
  el.make.disabled = !(state.cover && state.audio) || left === 0;
}

function refreshPreview() {
  if (!state.cover) return;
  showPreview(el.preview, buildJob({ cover: state.cover, audio: state.audio, choices: readChoices(el) }));
}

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
  const file = el.cover.files[0];
  if (!file) return;
  try {
    state.cover = await loadImage(file);
    el.coverLabel.textContent = file.name;
    say(null);
  } catch {
    state.cover = null;
    say('That picture could not be read. Try a JPG or PNG.');
  }
  refreshLeft();
  refreshPreview();
});

for (const id of ['shape', 'fit', 'wave', 'waveStyle', 'titleCard', 'zoom']) {
  el[id].addEventListener('change', refreshPreview);
}
el.title.addEventListener('input', refreshPreview);

el.make.addEventListener('click', async () => {
  const job = buildJob({ cover: state.cover, audio: state.audio, songFile: state.songFile, choices: readChoices(el) });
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
    countOneVideo();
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

fillOptions(el);
say(browserProblem());
refreshLeft();
