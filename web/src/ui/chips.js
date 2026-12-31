import { icon } from './icons.js';

// A row of choice chips (Material style), like the app's ChoiceChip rows.
// items: [{ key, label, locked?, swatch? }]. Calls onPick(key).
export function renderChips(box, items, selected, onPick) {
  box.innerHTML = '';
  for (const it of items) {
    const b = document.createElement('button');
    b.type = 'button';
    b.className = `chip${it.key === selected ? ' on' : ''}`;
    if (it.swatch) {
      const s = document.createElement('span');
      s.className = 'sw';
      s.style.background = it.swatch;
      b.append(s);
    }
    b.append(document.createTextNode(it.label));
    if (it.locked) b.insertAdjacentHTML('beforeend', `<span class="lock">${icon('lock')}</span>`);
    b.addEventListener('click', () => onPick(it.key));
    box.append(b);
  }
}
