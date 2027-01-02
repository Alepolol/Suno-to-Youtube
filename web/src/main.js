import { state, set, onChange } from './app/state.js';
import { refreshPro, finishPayment } from './app/pro-state.js';
import { takeWork } from './app/saved-work.js';
import { browserProblem } from './app/support.js';
import { renderPage, coverDone, placePreview } from './ui/page.js';
import { renderSong, setupSong, useSong } from './ui/steps/song.js';
import { renderCover, setupCover, useCovers } from './ui/steps/cover.js';
import { renderExtras, setupExtras } from './ui/steps/extras.js';
import { renderPublish, setupPublish } from './ui/steps/publish.js';
import { renderLive, setupLive } from './ui/live-preview.js';
import { setupLyrics } from './ui/lyrics-sheet.js';
import { setupDemo, stopDemo } from './ui/demo-player.js';
import { setupPaywall, renderPaywall, openPro, proMessage, countPaywall } from './ui/paywall.js';
import { drawIcons } from './ui/icons.js';
import { countOnce } from './app/count.js';
import { loadFont } from './render/lyric-styles.js';

function forceOpen() {
  const sheet = document.getElementById('proSheet');
  if (sheet && sheet.showModal) sheet.showModal();
  countPaywall();
}

function render() {
  try { renderPage(); } catch {}
  try { renderSong(); } catch {}
  try { renderCover(); } catch {}
  try { if (coverDone()) { renderExtras(); renderLive(); } } catch {}
  try { renderPublish(); } catch {}
  try { renderPaywall(); } catch {}
  try { drawIcons(); } catch {}
}

async function start() {
  countOnce('open');
  try { onChange(render); } catch {}
  try { placePreview(); } catch {}
  try { setupSong(); } catch {}
  try { setupCover(); } catch {}
  try { setupExtras(openPro); } catch {}
  try { setupLive(); } catch {}
  try { setupLyrics(); } catch {}
  try { setupDemo(); } catch {}
  try { setupPublish(openPro); } catch {}
  try { setupPaywall(); } catch {}

  const hero = document.getElementById('heroPro');
  const info = document.getElementById('openPro');
  if (hero) hero.onclick = forceOpen;
  if (info) info.onclick = forceOpen;

  try { render(); } catch {}
  try {
    const paid = await (async () => {
      const q = new URLSearchParams(location.search);
      const order = q.get('paid');
      if (!order) return null;
      openPro('Confirming your payment...', { counted: false }); // back from paying, not a new visit to the Pro sheet
      const r = await finishPayment(order);
      proMessage(r.error || 'Thank you! Pro is on. Save your Pro key below.');
      if (!r.error) { q.delete('paid'); history.replaceState(null,'',location.pathname+(q.size?'?'+q:'')+location.hash); }
      return r.error ? null : r;
    })();
    set({ pro: paid ?? (await refreshPro()) });
  } catch {}
  try { loadFont(state.choices.lyricFont).then(() => set({})); } catch {}
}

start();