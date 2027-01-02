import { state, set, choose } from '../../app/state.js';
import { decodeSong, titleFromFile } from '../../app/job.js';
import { toast } from '../toast.js';
import { countOnce } from '../../app/count.js';
import { readEmbeddedLyrics } from '../../app/embedded-lyrics.js';

// Part 1: choose the song and set its title (like song_step.dart).
const $ = (id) => document.getElementById(id);

function minutes(sec) {
  return `${Math.floor(sec / 60)}:${String(Math.round(sec % 60)).padStart(2, '0')}`;
}

export function renderSong() {
  const f = state.songFile;
  $('songPick').classList.toggle('picked', !!state.audio);
  $('songPick').querySelector('.pick-icon').dataset.icon = state.audio ? 'check' : 'music';
  $('songTitle').textContent = state.audio ? f.name : 'Choose a song';
  $('songSub').textContent = state.audio ? `${minutes(state.audio.duration)} · Tap to change` : 'An MP3, M4A or WAV';
  $('titleBox').hidden = !state.audio;
  if (document.activeElement !== $('title')) $('title').value = state.choices.title;
}

export async function useSong(file, { scroll = true } = {}) {
  $('songTitle').textContent = `Reading ${file.name}...`;
  try {
    const audio = await decodeSong(file);
    const changed = state.songFile && state.songFile !== file;
    set({ songFile: file, audio, blob: null, embeddedLyrics: await readEmbeddedLyrics(file) });
    countOnce('song');
    // Timings belong to the old song.
    if (changed && state.choices.lyrics.length) choose({ lyrics: [], lyricText: '' });
    if (!state.choices.title) choose({ title: titleFromFile(file.name) });
    // Stop at the title so it can be renamed; the cover comes after.
    if (scroll) setTimeout(() => $('titleBox').scrollIntoView({ behavior: 'smooth', block: 'center' }), 120);
  } catch {
    toast('That song could not be read. Try an MP3, M4A or WAV.');
    renderSong();
  }
}

export function setupSong() {
  $('songPick').addEventListener('click', () => $('songFile').click());
  $('songFile').addEventListener('change', () => {
    const file = $('songFile').files[0];
    if (file) useSong(file);
    $('songFile').value = '';
  });
  $('title').addEventListener('input', () => choose({ title: $('title').value }));
  $('copyTitle').addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText($('title').value);
      toast('Title copied');
    } catch {
      toast('Press and hold the title to copy it.');
    }
  });
}
