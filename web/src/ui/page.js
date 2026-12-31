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
  document.getElementById('liveBox').hidden = !coverDone();
  document.getElementById('sideWait').hidden = coverDone();
}

/**
 * Wide screen: the live preview sits in the right column, above Make video.
 * Phone: it sits at the top of Extras and stays pinned while you scroll.
 */
export function placePreview() {
  const wide = matchMedia('(min-width: 900px)');
  const place = () => {
    const box = document.getElementById('liveBox');
    const slot = document.getElementById(wide.matches ? 'sideSlot' : 'liveSlot');
    if (box.parentElement !== slot) slot.appendChild(box);
  };
  wide.addEventListener('change', place);
  place();
}

/** Brings the next part into view after a pick, so the user sees what's next. */
export function scrollToPart(n) {
  const sec = document.querySelector(`.step[data-step="${n}"]`);
  if (sec && !sec.hidden) setTimeout(() => sec.scrollIntoView({ behavior: 'smooth', block: 'start' }), 120);
}
