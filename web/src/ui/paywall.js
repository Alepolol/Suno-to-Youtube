import { PLANS } from '../../worker/plans.js';
import { startCheckout, cancelRenewal, openPortal } from '../app/pro-api.js';
import { savedKey, useKey } from '../app/pro-state.js';
import { saveWork } from '../app/saved-work.js';
import { state, set } from '../app/state.js';

// The Pro sheet (like the app's paywall screen): plans and Get Pro when not
// Pro; the Pro key, end date and Stop renewing when Pro.
const $ = (id) => document.getElementById(id);
const ringgit = (sen) => `RM${(sen / 100).toFixed(2)}`;
const dateText = (ms) => new Date(ms).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });
let plan = 'monthly';

function msg(t) {
  $('proMsg').textContent = t || '';
}

function renderPlans() {
  $('plans').innerHTML = Object.entries(PLANS).map(([key, p]) => `
    <button type="button" class="plan${key === plan ? ' on' : ''}" data-plan="${key}">
      <b>${ringgit(p.price)}</b><span>${key === 'monthly' ? 'every 31 days' : 'every 366 days, about 2 months free'}</span>
    </button>`).join('');
  for (const b of $('plans').querySelectorAll('.plan')) {
    b.addEventListener('click', () => { plan = b.dataset.plan; renderPlans(); });
  }
}

export function renderPaywall() {
  const s = state.pro;
  const manageExisting=!!s.stripeSubscription && !!savedKey();
  $('proOff').hidden = !!s.pro || (manageExisting && !!s.renews);
  $('proOn').hidden = !s.pro && !manageExisting;
  if (!s.pro && !manageExisting) return;
  $('proKey').textContent = savedKey() || '';
  const until = s.paidUntil ? dateText(s.paidUntil) : '';
  $('proLine').textContent = s.pro ? (s.renews ? `Pro is on. Renews on ${until}.` : `Pro is on until ${until}.`) : 'Pro is not active. Manage your existing billing below.';
  $('cancelPro').hidden = !s.renews;
  if ($('manageStripe')) $('manageStripe').hidden = !s.stripeSubscription;
}

/** Opens the sheet, with an optional line saying why. */
export function openPro(reason) {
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
    await saveWork({ songFile: state.songFile, coverFiles: state.coverFiles, choices: state.choices }).catch(() => {});
    const r = await startCheckout(plan, $('email').value.trim()).catch(() => ({ error: 'Could not reach OptiRender.' }));
    if (r.url) {
      location.href = r.url; // Stripe-hosted payment page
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

  const manage=document.createElement('button');
  manage.type='button'; manage.id='manageStripe'; manage.textContent='Manage billing';
  manage.hidden=true; $('cancelPro').after(manage);
  manage.addEventListener('click',async()=>{
    const r=await openPortal(savedKey()).catch(()=>({error:'Could not reach OptiRender.'}));
    if (r.url) location.href=r.url; else msg(r.error);
  });
  $('cancelPro').addEventListener('click', async () => {
    if (!confirm('Stop renewing Pro? You keep Pro until the date shown.')) return;
    const r = await cancelRenewal(savedKey());
    msg(r.error || 'Renewal stopped. You keep Pro until the date above.');
    if (!r.error) set({ pro: r });
  });
}
