import { PLANS } from '../../worker/plans.js';
import { startCheckout, cancelRenewal } from '../app/pro-api.js';
import { savedKey, useKey } from '../app/pro-state.js';

// The Pro box: plan picker and Get Pro when not Pro; the Pro key, end date
// and Stop renewing when Pro. Calls [onChange] with the new status.

const ringgit = (sen) => `RM${(sen / 100).toFixed(2)}`;
const dateText = (ms) => new Date(ms).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });

export function setupProPanel(el, onChange) {
  el.plans.innerHTML = Object.entries(PLANS).map(([key, p]) =>
    `<label class="plan"><input type="radio" name="plan" value="${key}" ${key === 'monthly' ? 'checked' : ''} />
      ${ringgit(p.price)} ${key === 'monthly' ? 'a month' : 'a year'}</label>`).join('');

  const msg = (t) => { el.proMsg.textContent = t || ''; };

  el.buy.addEventListener('click', async () => {
    const plan = el.plans.querySelector('input:checked').value;
    msg('Opening the payment page...');
    el.buy.disabled = true;
    const r = await startCheckout(plan, el.email.value.trim()).catch(() => ({ error: 'Could not reach OptiRender.' }));
    if (r.url) {
      location.href = r.url; // CHIP's own payment page
    } else {
      msg(r.error);
      el.buy.disabled = false;
    }
  });

  el.useKey.addEventListener('click', async () => {
    const r = await useKey(el.keyInput.value);
    msg(r.error || 'Pro is on for this browser.');
    if (!r.error) onChange(r);
  });

  el.copyKey.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(savedKey());
      msg('Pro key copied.');
    } catch {
      msg('Press and hold the key to copy it.');
    }
  });

  el.cancelPro.addEventListener('click', async () => {
    const r = await cancelRenewal(savedKey());
    msg(r.error || 'Renewal stopped. You keep Pro until the date above.');
    if (!r.error) onChange(r);
  });

  return {
    msg,
    show(status) {
      el.proOff.hidden = !!status.pro;
      el.proOn.hidden = !status.pro;
      if (!status.pro) return;
      el.proKey.textContent = savedKey() || '';
      const until = status.paidUntil ? dateText(status.paidUntil) : '';
      el.proLine.textContent = status.renews ? `Pro is on. Renews on ${until}.` : `Pro is on until ${until}.`;
      el.cancelPro.hidden = !status.renews;
    },
  };
}
