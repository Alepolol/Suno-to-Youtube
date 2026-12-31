import { state, set, choose } from '../app/state.js';
import { lyricLinesFrom, timeLines } from '../app/lyric-text.js';
import { stopPreview } from './live-preview.js';
import { toast } from './toast.js';

// The Lyrics sheet: paste the words, then sync them by tapping while the
// song plays. Same flow and words as the app's lyrics and sync screens.
// (The app's AI auto-sync needs a server, so the web has tapping only.)

const $ = (id) => document.getElementById(id);
const player = new Audio();
let playerFor = null;
let lines = [];
let starts = [];
let raf = 0;

const allTapped = () => starts.length >= lines.length;

function showEdit() {
  $('lyricEdit').hidden = false;
  $('lyricSync').hidden = true;
  const fromFile = state.embeddedLyrics && !state.choices.lyricText;
  if (!$('lyricText').value) $('lyricText').value = state.choices.lyricText || state.embeddedLyrics || '';
  $('lyricIntro').textContent = fromFile
    ? 'Found the lyrics inside your song. Edit them if you like.'
    : 'Paste your lyrics. Tags like [Verse 1] and notes like (softly) are removed automatically.';
  $('lyricIntro').classList.toggle('accent', !!fromFile);
  $('removeLyrics').hidden = !state.choices.lyrics.length;
  count();
}

function count() {
  const n = lyricLinesFrom($('lyricText').value).length;
  $('lyricCount').textContent = `${n} ${n === 1 ? 'line' : 'lines'} will show on screen`;
  $('startSync').disabled = n === 0;
  $('startSync').textContent = state.choices.lyrics.length ? 'Sync again by tapping' : 'Sync by tapping';
}

export function openLyrics() {
  stopPreview();
  $('lyricText').value = '';
  showEdit();
  $('lyricSheet').showModal();
}

function line(i) {
  return i >= 0 && i < lines.length ? lines[i] : '';
}

function showSync() {
  const next = starts.length;
  $('syncTitle').textContent = `Sync lyrics ${starts.length}/${lines.length}`;
  $('syncPrev').textContent = line(next - 1);
  $('syncNow').textContent = allTapped() ? 'Tap Done when the last line finishes.' : line(next);
  $('syncNext').textContent = line(next + 1);
  $('syncLabel').textContent = allTapped() ? 'All lines tapped' : 'TAP WHEN THIS STARTS';
  $('syncTap').hidden = allTapped();
  $('syncDone').hidden = !allTapped();
  $('syncUndo').disabled = !starts.length;
  $('syncPause').textContent = player.paused ? 'Play' : 'Pause';
}

function tick() {
  $('syncBar').style.width = `${(player.currentTime / (player.duration || 1)) * 100}%`;
  raf = requestAnimationFrame(tick);
}

function stopSync() {
  player.pause();
  cancelAnimationFrame(raf);
}

async function play() {
  try {
    await player.play();
  } catch {
    toast('Tap Play to start the song.');
  }
  cancelAnimationFrame(raf);
  tick();
  showSync();
}

function tap() {
  if (allTapped() || $('syncRun').hidden) return;
  starts.push(player.currentTime);
  navigator.vibrate?.(10);
  showSync();
}

function undo() {
  if (!starts.length) return;
  const last = starts.pop();
  player.currentTime = Math.max(0, last - 3); // rewind so you can tap it again
  showSync();
}

function finish() {
  const lastEnd = player.ended ? player.duration : player.currentTime;
  stopSync();
  const timed = timeLines(lines, starts, { lastEnd });
  choose({ lyrics: timed, lyricText: $('lyricText').value });
  $('lyricSheet').close();
  toast(`${timed.length} lines synced. Press play on the preview to check them.`);
}

export function setupLyrics() {
  $('lyricText').addEventListener('input', count);
  $('closeLyrics').addEventListener('click', () => $('lyricSheet').close());
  $('lyricSheet').addEventListener('close', stopSync);
  $('removeLyrics').addEventListener('click', () => {
    choose({ lyrics: [], lyricText: '' });
    $('lyricSheet').close();
  });
  $('startSync').addEventListener('click', () => {
    lines = lyricLinesFrom($('lyricText').value);
    if (!lines.length) return;
    starts = [];
    if (playerFor !== state.songFile) {
      if (player.src) URL.revokeObjectURL(player.src);
      player.src = URL.createObjectURL(state.songFile);
      playerFor = state.songFile;
    }
    player.currentTime = 0;
    $('lyricEdit').hidden = true;
    $('lyricSync').hidden = false;
    $('syncIntro').hidden = false;
    $('syncRun').hidden = true;
    $('syncTitle').textContent = `Sync lyrics 0/${lines.length}`;
  });
  $('syncBack').addEventListener('click', () => {
    stopSync();
    showEdit();
  });
  $('syncPlay').addEventListener('click', () => {
    $('syncIntro').hidden = true;
    $('syncRun').hidden = false;
    player.currentTime = 0;
    play();
  });
  $('syncTap').addEventListener('pointerdown', (e) => {
    e.preventDefault();
    tap();
  });
  $('syncDone').addEventListener('click', finish);
  $('syncUndo').addEventListener('click', undo);
  $('syncPause').addEventListener('click', () => (player.paused ? play() : (stopSync(), showSync())));
  $('syncRestart').addEventListener('click', () => {
    starts = [];
    player.currentTime = 0;
    play();
  });
  player.addEventListener('ended', () => {
    cancelAnimationFrame(raf);
    if (allTapped() && !$('lyricSync').hidden) finish();
    else showSync();
  });
  document.addEventListener('keydown', (e) => {
    if (e.code !== 'Space' || !$('lyricSheet').open || $('syncRun').hidden) return;
    e.preventDefault();
    if (allTapped()) finish();
    else tap();
  });
}

/** For the tile: what the lyrics are set to now. */
export function lyricsSummary() {
  const n = state.choices.lyrics.length;
  return n ? `${n} lines synced · tap to edit` : 'Words on screen, in time with the song';
}
