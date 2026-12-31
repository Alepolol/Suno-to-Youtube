import { state, set, choose } from '../../app/state.js';
import { WAVES, FREE_WAVES } from '../../render/wave.js';
import { THEMES, FREE_THEME, swatch } from '../../render/themes.js';
import { renderChips } from '../chips.js';
import { icon } from '../icons.js';
import { useCovers } from './cover.js';

// Part 3: extras and style (like extras_step.dart and style_controls.dart).
// Free users see Pro extras locked; tapping one opens the Pro sheet.
// Wave styles and colours can be tried on the preview by anyone.
const $ = (id) => document.getElementById(id);

export function renderExtras() {
  const pro = state.pro.pro;
  const c = state.choices;
  $('wave').checked = c.wave;
  $('zoom').checked = c.zoom;
  $('titleCard').checked = c.titleCard;
  $('zoomTile').querySelector('.switch').hidden = !pro;
  $('zoomTile').querySelector('.tile-end')?.remove();
  if (!pro) $('zoomTile').insertAdjacentHTML('beforeend', `<span class="tile-end">${icon('lock')}</span>`);

  const n = state.covers.length;
  $('slideSub').textContent = n > 1 ? `${n} photos with smooth fades` : 'Add more photos that fade through the song';
  $('slideEnd').innerHTML = !pro ? icon('lock') : n > 1 ? `<button class="chip" id="clearSlides">Use 1 photo</button>` : icon('add');
  $('clearSlides')?.addEventListener('click', (e) => {
    e.stopPropagation();
    set({ covers: state.covers.slice(0, 1), coverFiles: state.coverFiles.slice(0, 1) });
  });

  $('styleNote').hidden = pro;
  renderChips($('waveChips'), Object.entries(WAVES).map(([key, label]) => ({ key, label, locked: !pro && !FREE_WAVES.includes(key) })),
    c.wave ? c.waveStyle : null, (waveStyle) => choose({ waveStyle, wave: true }));
  renderChips($('themeChips'), Object.entries(THEMES).map(([key, t]) => ({ key, label: t.label, swatch: swatch(key), locked: !pro && key !== FREE_THEME })),
    c.theme, (theme) => choose({ theme }));
}

export function setupExtras(openPro) {
  const toggle = (id, key) => {
    $(id).addEventListener('change', () => choose({ [key]: $(id).checked }));
    $(id).closest('.tile').addEventListener('click', (e) => {
      if (e.target.closest('.switch')) return;
      if (key === 'zoom' && !state.pro.pro) return openPro('Moving picture is a Pro extra.');
      choose({ [key]: !state.choices[key] });
    });
  };
  toggle('wave', 'wave');
  toggle('zoom', 'zoom');
  toggle('titleCard', 'titleCard');
  $('slideTile').addEventListener('click', () => {
    if (!state.pro.pro) return openPro('Photo slideshow is a Pro extra.');
    $('slideFiles').click();
  });
  $('slideFiles').addEventListener('change', () => {
    const files = [...$('slideFiles').files];
    if (files.length) useCovers(files, { add: true });
    $('slideFiles').value = '';
  });
}
