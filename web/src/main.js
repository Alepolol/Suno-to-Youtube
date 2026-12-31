import { state, set, onChange } from './app/state.js';
import { refreshPro, finishPayment } from './app/pro-state.js';
import { takeWork } from './app/saved-work.js';
import { browserProblem } from './app/support.js';
import { renderWizard, setupWizard, goTo } from './ui/wizard.js';
import { renderSong, setupSong, useSong } from './ui/steps/song.js';
import { renderCover, setupCover, useCovers } from './ui/steps/cover.js';
import { renderExtras, setupExtras } from './ui/steps/extras.js';
import { renderPublish, setupPublish } from './ui/steps/publish.js';
import { renderLive, setupLive, stopPreview } from './ui/live-preview.js';
import { setupPaywall, renderPaywall, openPro, proMessage } from './ui/paywall.js';
import { drawIcons } from './ui/icons.js';

// Wires the page together: four steps like the Android app, a live preview,
// the Pro sheet, and coming back from CHIP's payment page.

function render() {
  renderWizard();
  renderSong();
  renderCover();
  if (state.step === 2) {
    renderExtras();
    renderLive();
  }
  renderPublish();
  renderPaywall();
  drawIcons();
}

function onEnter(step) {
  if (step !== 2) stopPreview();
}

/** Back from CHIP: ?paid=<order>, ?payment=failed or cancelled. */
async function handleReturn() {
  const q = new URLSearchParams(location.search);
  const back = q.get('paid') || q.get('payment');
  history.replaceState(null, '', location.pathname);
  if (!back) return null;
  // Put the user's song, pictures and choices back first.
  const work = await takeWork();
  if (work) {
    set({ choices: work.choices });
    if (work.songFile) await useSong(work.songFile);
    if (work.coverFiles?.length) await useCovers(work.coverFiles);
    set({ step: work.step ?? 0 });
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
  setupWizard(onEnter);
  setupSong();
  setupCover();
  setupExtras(openPro);
  setupLive();
  setupPublish(openPro, (step) => goTo(step, onEnter));
  setupPaywall();
  const problem = browserProblem();
  document.getElementById('problem').hidden = !problem;
  document.getElementById('problem').textContent = problem || '';
  render();
  const paid = await handleReturn();
  set({ pro: paid ?? (await refreshPro()) });
}
start();
