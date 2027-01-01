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

function showError(msg) {
  const el = document.getElementById('problem');
  if (el) {
    el.hidden = false;
    el.textContent = 'DEBUG: ' + msg;
    el.style.color = 'red';
    el.style.fontWeight = 'bold';
  }
  alert('DEBUG ERROR:\n' + msg);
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
  try {
    onChange(render);
    placePreview();
    setupSong();
    setupCover();
    setupExtras(openPro);
    setupLive();
    setupLyrics();
    setupDemo();
    document.getElementById('heroPro').addEventListener('click', () => openPro());
    document.getElementById('livePlay').addEventListener('click', stopDemo);
    setupPublish(openPro);
    setupPaywall();
    const problem = browserProblem();
    document.getElementById('problem').hidden = !problem;
    document.getElementById('problem').textContent = problem || '';
    render();
    const paid = await handleReturn();
    set({ pro: paid ?? (await refreshPro()) });
    loadFont(state.choices.lyricFont).then(() => set({}));
  } catch (e) {
    showError(e.message + '\n' + (e.stack || ''));
  }
}

start().catch(e => showError(e.message + '\n' + (e.stack || '')));