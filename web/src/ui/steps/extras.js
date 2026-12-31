import { state, set, choose } from '../../app/state.js';
import { WAVES, FREE_WAVES } from '../../render/wave.js';
import { THEMES, FREE_THEME, swatch } from '../../render/themes.js';
import { renderChips } from '../chips.js';
import { icon } from '../icons.js';
import { useCovers } from './cover.js';
import { FONTS, EFFECTS, MOTIONS, POSITIONS, loadFont } from '../../render/lyric-styles.js';
import { PRESETS } from '../../render/presets.js';
import { openLyrics, lyricsSummary } from '../lyrics-sheet.js';
import { BEAT_STYLES } from '../../render/beat-fx.js';

const LOOK_DEFAULTS = { font: 'clean', effect: 'shadow', motion: 'none', position: 'bottom', waveStyle: 'classic', theme: 'white' };

/** Applies a ready-made look (wave, colours and lyric style together). */
function useLook(name) {
  const p = { ...LOOK_DEFAULTS, ...PRESETS.find((x) => x.name === name) };
  choose({ lyricFont: p.font, lyricEffect: p.effect, lyricMotion: p.motion, lyricPosition: p.position, waveStyle: p.waveStyle, theme: p.theme });
  fontChanged(p.font);
}

/** Loads a lyric font, then redraws so the preview shows it. */
function fontChanged(key) {
  loadFont(key).then(() => set({}));
}

function currentLook(c) {
  return PRESETS.find((x) => {
    const p = { ...LOOK_DEFAULTS, ...x };
    return p.font === c.lyricFont && p.effect === c.lyricEffect && p.motion === c.lyricMotion && p.position === c.lyricPosition && p.waveStyle === c.waveStyle && p.theme === c.theme;
  })?.name;
}

// Part 3: extras and style (like extras_step.dart and style_controls.dart).
// Free users see Pro extras locked; tapping one opens the Pro sheet.
// Wave styles and colours can be tried on the preview by anyone.
const $ = (id) => document.getElementById(id);

export function renderExtras() {
  const pro = state.pro.pro;
  const c = state.choices;
  $('wave').checked = c.wave;
  $('zoom').checked = c.zoom;
  $('beat').checked = !!c.beat;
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

  $('lyricsSub').textContent = lyricsSummary();
  $('lyricsEnd').innerHTML = pro ? icon(c.lyrics.length ? 'check' : 'add') : icon('lock');

  $('styleNote').hidden = pro;
  renderChips($('lookChips'), PRESETS.map((p) => ({ key: p.name, label: p.name })), currentLook(c), useLook);
  $('beatStyle').hidden = !c.beat;
  if (c.beat) renderChips($('beatChips'), Object.entries(BEAT_STYLES).map(([key, label]) => ({ key, label })), c.beat, (beat) => choose({ beat }));
  $('lyricStyle').hidden = !c.lyrics.length;
  if (c.lyrics.length) {
    renderChips($('fontChips'), Object.entries(FONTS).map(([key, f]) => ({ key, label: f.label })), c.lyricFont, (lyricFont) => {
      choose({ lyricFont });
      fontChanged(lyricFont);
    });
    renderChips($('effectChips'), Object.entries(EFFECTS).map(([key, label]) => ({ key, label })), c.lyricEffect, (lyricEffect) => choose({ lyricEffect }));
    renderChips($('motionChips'), Object.entries(MOTIONS).map(([key, label]) => ({ key, label })), c.lyricMotion, (lyricMotion) => choose({ lyricMotion }));
    renderChips($('positionChips'), Object.entries(POSITIONS).map(([key, label]) => ({ key, label })), c.lyricPosition, (lyricPosition) => choose({ lyricPosition }));
  }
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
  // Anyone can try the beat on the preview; it goes into a video with Pro.
  const flipBeat = () => choose({ beat: state.choices.beat ? null : 'both' });
  $('beat').addEventListener('change', flipBeat);
  $('beatTile').addEventListener('click', (e) => {
    if (!e.target.closest('.switch')) flipBeat();
  });
  // Anyone can add lyrics and see them on the preview; they go into a video with Pro.
  $('lyricsTile').addEventListener('click', openLyrics);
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
