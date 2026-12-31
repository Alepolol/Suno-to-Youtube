import { state } from '../app/state.js';

// One long page. Each part shows once the one before it is done:
// song first, then the cover, then extras and Make video together,
// so Make video is only offered when the video has everything it needs.

export const songDone = () => !!state.audio;
export const coverDone = () => songDone() && state.covers.length > 0;

export function renderPage() {
  const show = [true, songDone(), coverDone(), coverDone()];
  for (const sec of document.querySelectorAll('.step')) {
    const want = show[Number(sec.dataset.step)];
    if (sec.hidden === want) sec.hidden = !want;
  }
}

/** Brings the next part into view after a pick, so the user sees what's next. */
export function scrollToPart(n) {
  const sec = document.querySelector(`.step[data-step="${n}"]`);
  if (sec && !sec.hidden) setTimeout(() => sec.scrollIntoView({ behavior: 'smooth', block: 'start' }), 120);
}
