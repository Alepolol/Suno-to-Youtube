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
import { setupPaywall, renderPaywall, openPro, proMessage } from './ui/paywall.js';
import { drawIcons } from './ui/icons.js';
import { loadFont } from './render/lyric-styles.js';

function safe(id, fn) {
  const el = document.getElementById(id);
  if (el) fn(el);
}

function render() {
  renderPage();
  renderSong();
  renderCover();
  if (coverDone()) {
    renderExtras();
    renderLive();
  }
  renderPublish();
  renderPaywall();
  drawIcons();
}

async function handleReturn() {
  const q = new URLSearchParams(location.search);
  const back = q.get('paid') || q.get('payment');
  history.replaceState(null, '', location.pathname);
  if (!back) return null;
  const work = await takeWork();
  if (work) {
    set({ choices: work.choices });
    if (work.songFile) await useSong(work.songFile, { scroll: false });
    if (work.coverFiles?.length) await useCovers(work.coverFiles, { scroll: false });
  }
  if (q.get('payment') === 'failed') openPro('The payment did not go through. You have not been charged.');
  if (q.get('payment') === 'cancelled') openPro('Payment cancelled.');
  const order = q.get('paid');
  if (!order) return null;
  openPro('Confirming your payment...');
  const r = await finishPayment(order);
  proMessage(r.error || 'Thank you! Pro is on. Save your Pro key below.');
  return r.error ? null : r;
}

async function start() {
  onChange(render);
  placePreview();
  setupSong();
  setupCover();
  setupExtras(openPro);
  setupLive();
  setupLyrics();
  setupDemo();
  safe('heroPro', el => el.addEventListener('click', () => openPro()));
  safe('livePlay', el => el.addEventListener('click', stopDemo));
  setupPublish(openPro);
  setupPaywall();
  const problem = browserProblem();
  const p = document.getElementById('problem');
  if (p) {
    p.hidden = !problem;
    p.textContent = problem || '';
  }
  render();
  const paid = await handleReturn();
  set({ pro: paid ?? (await refreshPro()) });
  loadFont(state.choices.lyricFont).then(() => set({}));
}

start();