// Everything the user has chosen, in one place (like the app's VideoDraft).
// Screens call set() and listen with onChange(), so they always agree.

const listeners = new Set();

export const state = {
  step: 0,
  songFile: null, // the File the user picked
  audio: null, // decoded AudioBuffer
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
