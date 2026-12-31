// Everything the user has chosen, in one place (like the app's VideoDraft).
// Screens call set() and listen with onChange(), so they always agree.

const listeners = new Set();

export const state = {
  songFile: null, // the File the user picked
  audio: null, // decoded AudioBuffer
  embeddedLyrics: null, // lyrics Suno put inside the song file, if any
  coverFiles: [], // picture Files (more than 1 = slideshow)
  covers: [], // the same pictures, ready to draw
  choices: {
    title: '',
    shape: 'original',
    fit: 'blur',
    wave: true,
    waveStyle: 'classic',
    theme: 'white',
    titleCard: false,
    zoom: false,
    beat: null, // null (off), 'pulse', 'flash', 'both' or 'shake'
    lyrics: [], // timed lines: { text, start, end } in seconds
    lyricText: '', // what the user pasted
    lyricFont: 'clean',
    lyricEffect: 'shadow',
    lyricMotion: 'fade',
    lyricPosition: 'bottom',
  },
  pro: { pro: false },
  blob: null, // the finished MP4
  rendering: false,
};

export function set(changes) {
  Object.assign(state, changes);
  for (const fn of listeners) fn(state);
}

export function choose(changes) {
  // Any change means the finished video no longer matches: make it again.
  set({ choices: { ...state.choices, ...changes }, blob: null });
}

export function onChange(fn) {
  listeners.add(fn);
}
