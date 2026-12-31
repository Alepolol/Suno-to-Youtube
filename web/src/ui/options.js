import { SHAPES, FITS } from '../render/shapes.js';
import { WAVES } from '../render/wave.js';

// Fills the drop-down lists from the same tables the renderer uses.
function fill(select, table, labelOf = (v) => v) {
  for (const [key, value] of Object.entries(table)) {
    const o = document.createElement('option');
    o.value = key;
    o.textContent = labelOf(value);
    select.append(o);
  }
}

export function fillOptions(el) {
  fill(el.shape, SHAPES, (s) => s.label);
  fill(el.fit, FITS);
  fill(el.waveStyle, WAVES);
}

/** What the user has picked right now. */
export function readChoices(el) {
  return {
    title: el.title.value.trim(),
    shape: el.shape.value,
    fit: el.fit.value,
    wave: el.wave.checked,
    waveStyle: el.waveStyle.value,
    titleCard: el.titleCard.checked,
    zoom: el.zoom.checked,
  };
}
