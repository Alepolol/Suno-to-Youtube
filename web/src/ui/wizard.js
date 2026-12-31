import { state, set } from '../app/state.js';

// The four screens, one at a time, with the app's header (progress bars,
// "STEP 2 OF 4", gradient title) and the Back / Next bar.

export const STEPS = [
  ['Your song', 'Pick your track.'],
  ['Your cover', 'Pick a picture and how it sits in the frame.'],
  ['Extras', 'Make it a proper music video.'],
  ['Publish', 'Make the video, then send it to YouTube.'],
];

const $ = (id) => document.getElementById(id);

/** Can the user move on from this step yet? */
function canGoNext() {
  if (state.step === 0) return !!state.audio;
  if (state.step === 1) return state.covers.length > 0;
  return state.step === 2;
}

export function goTo(step, onEnter) {
  set({ step });
  window.scrollTo({ top: 0 });
  onEnter?.(step);
}

export function renderWizard() {
  const s = state.step;
  $('bars').innerHTML = STEPS.map((_, i) => `<span class="${i <= s ? 'on' : ''}"></span>`).join('');
  $('stepCount').textContent = `STEP ${s + 1} OF ${STEPS.length}`;
  $('stepTitle').textContent = STEPS[s][0];
  $('stepSub').textContent = STEPS[s][1];
  for (const sec of document.querySelectorAll('.step')) sec.hidden = Number(sec.dataset.step) !== s;
  $('back').hidden = s === 0;
  $('back').disabled = state.rendering;
  $('next').hidden = s === STEPS.length - 1;
  $('next').disabled = !canGoNext() || state.rendering;
}

export function setupWizard(onEnter) {
  $('back').addEventListener('click', () => state.step > 0 && goTo(state.step - 1, onEnter));
  $('next').addEventListener('click', () => canGoNext() && goTo(state.step + 1, onEnter));
}
