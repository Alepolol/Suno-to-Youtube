import { state, set, choose } from '../../app/state.js';
import { buildJob } from '../../app/job.js';
import { loadFont } from '../../render/lyric-styles.js';
import { SHAPES, FITS } from '../../render/shapes.js';
import { makeVideo, RenderCancelled } from '../../render/make-video.js';
import { videosLeftToday, countOneVideo, FREE_PER_DAY } from '../../app/daily-limit.js';
import { proFeaturesUsed } from '../../app/pro-rules.js';
import { youtubeText } from '../../app/youtube-text.js';
import { canShareVideo, shareVideo, downloadVideo, safeName } from '../../app/share.js';
import { keepScreenOn, letScreenSleep } from '../../app/wake-lock.js';
import { drawCover } from './cover.js';
import { stopPreview } from '../live-preview.js';
import { toast } from '../toast.js';
import { count } from '../../app/count.js';

// Part 4: make the video, then share it (like publish_step.dart).
const $ = (id) => document.getElementById(id);
let abort = null;
let startedAt = 0;

function extrasSummary() {
  const c = state.choices;
  return [
    state.covers.length > 1 && `Slideshow: ${state.covers.length} photos`,
    c.lyrics?.length && `Lyrics: ${c.lyrics.length} lines`,
    c.wave && 'Sound wave',
    c.zoom && 'Moving picture',
    c.beat && 'Beat effects',
    c.titleCard && 'Title card',
  ].filter(Boolean).join(' · ');
}

function showProgress(f) {
  $('bar').style.width = `${Math.round(f * 100)}%`;
  $('stage').textContent = `Making your video ${Math.round(f * 100)}%`;
  const spent = (performance.now() - startedAt) / 1000;
  const left = f > 0.05 ? Math.max(0, Math.round((spent / f) * (1 - f))) : null;
  $('timeLeft').textContent = left == null ? '' : left >= 60 ? `About ${Math.ceil(left / 60)} min left` : `About ${left} s left`;
}

function renderYoutube() {
  const yt = youtubeText({ title: state.choices.title, about: $('about').value, credit: $('credit').checked });
  $('ytTitle').textContent = yt.title;
  $('ytDesc').textContent = yt.description.replace(/\n+/g, ' ');
  $('ytTags').textContent = yt.tags;
  return yt;
}

export function renderPublish() {
  const c = state.choices;
  $('sumTitle').textContent = c.title || 'Untitled';
  $('sumLayout').textContent = c.shape === 'original' ? SHAPES.original.label : `${SHAPES[c.shape].label} · ${FITS[c.fit]}`;
  $('sumExtras').textContent = extrasSummary();
  if (state.covers.length) drawCover($('summaryThumb'), 200);
  const left = state.pro.pro ? null : videosLeftToday();
  $('left').textContent = left == null ? 'Pro: unlimited videos' : `${left} of ${FREE_PER_DAY} free videos left today`;
  $('make').disabled = state.rendering || left === 0;
  $('makeBox').hidden = state.rendering || !!state.blob;
  $('progressBox').hidden = !state.rendering;
  $('doneBox').hidden = !state.blob || state.rendering;
  if (state.blob) renderYoutube();
}

async function make(openPro) {
  const needsPro = proFeaturesUsed(state.choices, state.covers.length);
  if (needsPro.length && !state.pro.pro) {
    return openPro(`Your video uses Pro: ${needsPro.join(', ')}. Get Pro, or switch ${needsPro.length > 1 ? 'them' : 'it'} off in Extras.`);
  }
  stopPreview();
  keepScreenOn(); // first, while the tap on Make video still counts
  await loadFont(state.choices.lyricFont);
  const job = buildJob({ covers: state.covers, audio: state.audio, songFile: state.songFile, choices: state.choices });
  abort = new AbortController();
  startedAt = performance.now();
  set({ rendering: true, blob: null });
  count('render_start');
  showProgress(0);
  try {
    const blob = await makeVideo(job, { signal: abort.signal, onProgress: showProgress });
    count('render_done');
    if (!state.pro.pro) countOneVideo();
    $('result').src = URL.createObjectURL(blob);
    set({ rendering: false, blob });
  } catch (e) {
    set({ rendering: false });
    count(e instanceof RenderCancelled ? 'render_cancel' : 'render_fail');
    if (!(e instanceof RenderCancelled)) toast(`The video could not be made: ${e.message}`);
  } finally {
    await letScreenSleep();
  }
}

export function setupPublish(openPro) {
  $('make').addEventListener('click', () => make(openPro));
  $('stop').addEventListener('click', () => abort?.abort());
  $('share').addEventListener('click', async () => {
    const file = new File([state.blob], safeName(state.choices.title), { type: 'video/mp4' });
    if (canShareVideo(file)) {
      try { await shareVideo(file); } catch {} // closed the share sheet
    } else {
      downloadVideo(state.blob, file.name);
      toast('Saved. Upload it at youtube.com.');
    }
  });
  $('download').addEventListener('click', () => downloadVideo(state.blob, safeName(state.choices.title)));
  $('about').addEventListener('input', renderYoutube);
  $('credit').addEventListener('change', renderYoutube);
  for (const row of document.querySelectorAll('.copy-row')) {
    row.addEventListener('click', async () => {
      const text = renderYoutube()[row.dataset.copy];
      try {
        await navigator.clipboard.writeText(text);
        toast(`${row.querySelector('b').textContent} copied`);
      } catch {
        toast('Copy did not work in this browser.');
      }
    });
  }
  // Same look: keep the cover and every choice, pick the next song.
  $('sameLook').addEventListener('click', () => {
    set({ songFile: null, audio: null, blob: null, embeddedLyrics: null });
    choose({ title: '', lyrics: [], lyricText: '' }); // lyrics belong to the old song
    window.scrollTo({ top: 0, behavior: 'smooth' });
  });
  $('startOver').addEventListener('click', () => {
    if (!confirm('Start from scratch? Your song and pictures are cleared.')) return;
    location.href = location.pathname;
  });
}
