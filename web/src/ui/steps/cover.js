import { state, set, choose } from '../../app/state.js';
import { loadImages, buildJob } from '../../app/job.js';
import { SHAPES, FITS } from '../../render/shapes.js';
import { drawSlides } from '../../render/slides.js';
import { renderChips } from '../chips.js';
import { toast } from '../toast.js';
import { scrollToPart } from '../page.js';
import { countOnce } from '../../app/count.js';

// Part 2: the cover picture and the layout (like cover_step.dart and
// layout_picker.dart). The preview shows exactly how it sits in the frame.
const $ = (id) => document.getElementById(id);

const HINTS = {
  original: 'Video takes the exact shape of your photo. No bars.',
  landscape: 'Fills the screen when the phone is sideways.',
  portrait: 'Fills the screen when the phone is upright. Songs 3 minutes or shorter may show up as Shorts.',
  square: 'Square, like an album cover.',
  fourFive: 'Slightly tall, good for feeds.',
};

/** Draws the framed first picture into [canvas], at most [max] px wide/tall. */
export function drawCover(canvas, max = 900) {
  const job = buildJob({ covers: state.covers.slice(0, 1), audio: null, choices: { ...state.choices, zoom: false } });
  const scale = Math.min(1, max / Math.max(job.width, job.height));
  canvas.width = Math.round(job.width * scale);
  canvas.height = Math.round(job.height * scale);
  const ctx = canvas.getContext('2d');
  ctx.save();
  ctx.scale(scale, scale);
  drawSlides(ctx, job, 0);
  ctx.restore();
}

export function renderCover() {
  const has = state.covers.length > 0;
  $('coverPick').classList.toggle('picked', has);
  $('coverPick').querySelector('.pick-icon').dataset.icon = has ? 'check' : 'image';
  $('coverTitle').textContent = has ? state.coverFiles[0].name : 'Choose a cover';
  $('coverSub').textContent = has ? 'Tap to change' : 'Any photo or artwork';
  $('layoutBox').hidden = !has;
  if (!has) return;
  const c = state.choices;
  renderChips($('shapeChips'), Object.entries(SHAPES).map(([key, s]) => ({ key, label: s.label })), c.shape, (shape) => choose({ shape }));
  $('fitBox').hidden = c.shape === 'original';
  renderChips($('fitChips'), Object.entries(FITS).map(([key, label]) => ({ key, label })), c.fit, (fit) => choose({ fit }));
  $('shapeHint').textContent = HINTS[c.shape];
  drawCover($('coverPreview'));
}

export async function useCovers(files, { add = false, scroll = !add } = {}) {
  try {
    const imgs = await loadImages(files);
    const coverFiles = add ? [...state.coverFiles, ...files].slice(0, 10) : [...files].slice(0, 10);
    const covers = add ? [...state.covers, ...imgs].slice(0, 10) : imgs;
    set({ coverFiles, covers, blob: null });
    countOnce('cover');
    if (scroll) scrollToPart(2);
  } catch {
    toast('A picture could not be read. Try JPG or PNG.');
  }
}

export function setupCover() {
  $('coverPick').addEventListener('click', () => $('coverFile').click());
  $('coverFile').addEventListener('change', () => {
    const files = [...$('coverFile').files];
    if (files.length) useCovers(files);
    $('coverFile').value = '';
  });
}
