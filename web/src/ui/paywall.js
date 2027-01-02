import { PLANS } from '../../worker/plans.js';
import { startCheckout, cancelRenewal } from '../app/pro-api.js';
import { savedKey, useKey } from '../app/pro-state.js';
import { saveWork } from '../app/saved-work.js';
import { state, set } from '../app/state.js';
import { countOnce } from '../app/count.js';

// The Pro sheet (like the app's paywall screen): plans and Get Pro when not
// Pro; the Pro key, end date and Stop renewing when Pro.
const $ = (id) => document.getElementById(id);
const ringgit = (sen) => `RM${(sen / 100).toFixed(2)}`;
const dateText = (ms) => new Date(ms).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });
let plan = 'monthly';

function msg(t) {
  $('proMsg').textContent = t || '';
}

const PLAN_TEXT = {
  monthly: 'a month',
  yearly: 'a year, about 2 months free',
  lifetime: 'once. Pro forever, nothing renews',
};

function renderPlans() {
  $('plans').innerHTML = Object.entries(PLANS).map(([key, p]) => `
    <button type="button" class="plan${key === plan ? ' on' : ''}${p.lifetime ? ' wide' : ''}" data-plan="${key}">
      ${p.lifetime ? '<em class="plan-badge">Pay once</em><small>Lifetime</small>' : ''}
      <b>${ringgit(p.price)}</b><span>${PLAN_TEXT[key] ?? ''}</span>
    </button>`).join('');
  for (const b of $('plans').querySelectorAll('.plan')) {
    b.addEventListener('click', () => { plan = b.dataset.plan; renderPlans(); });
  }
  const once = !!PLANS[plan]?.lifetime;
  $('buy').textContent = once ? 'Get lifetime Pro' : 'Get Pro';
  $('lifetimeNote').hidden = !once;
}

export function renderPaywall() {
  const s = state.pro;
  $('proOff').hidden = !!s.pro;
  $('proOn').hidden = !s.pro;
  if (!s.pro) return;
  $('proKey').textContent = savedKey() || '';
  const until = s.paidUntil ? dateText(s.paidUntil) : '';
  $('proLine').textContent = s.lifetime
    ? 'You have lifetime Pro. It never runs out.'
    : s.renews ? `Pro is on. Renews on ${until}.` : `Pro is on until ${until}.`;
  $('cancelPro').hidden = !s.renews || !!s.lifetime;
}

/** Counts that someone without Pro saw the Pro sheet. */
export function countPaywall() {
  if (!state.pro.pro) countOnce('paywall');
}

/** Opens the sheet, with an optional line saying why. */
export function openPro(reason, { counted = true } = {}) {
  if (counted) countPaywall();
  msg(reason);
  renderPaywall();
  $('proSheet').showModal();
}

export function proMessage(text) {
  msg(text);
}

export function setupPaywall() {
  renderPlans();
  $('closePro').addEventListener('click', () => $('proSheet').close());
  $('openPro').addEventListener('click', () => openPro());

  $('buy').addEventListener('click', async () => {
    msg('Opening the payment page...');
    $('buy').disabled = true;
    // Keep the user's work, so they come back to it after paying.
    await saveWork({ songFile: state.songFile, coverFiles: state.coverFiles, choices: state.choices });
    const r = await startCheckout(plan, $('email').value.trim()).catch(() => ({ error: 'Could not reach OptiRender.' }));
    if (r.url) {
      countOnce('checkout');
      location.href = r.url; // CHIP's own payment page
    } else {
      msg(r.error);
      $('buy').disabled = false;
    }
  });

  $('useKey').addEventListener('click', async () => {
    const r = await useKey($('keyInput').value);
    msg(r.error || 'Pro is on for this browser.');
    if (!r.error) set({ pro: r });
  });

  $('copyKey').addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(savedKey());
      msg('Pro key copied.');
    } catch {
      msg('Press and hold the key to copy it.');
    }
  });

  $('cancelPro').addEventListener('click', async () => {
    if (!confirm('Stop renewing Pro? You keep Pro until the date shown.')) return;
    const r = await cancelRenewal(savedKey());
    msg(r.error || 'Renewal stopped. You keep Pro until the date above.');
    if (!r.error) set({ pro: r });
  });
}
