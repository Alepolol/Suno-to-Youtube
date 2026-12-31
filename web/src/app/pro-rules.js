import { FREE_WAVES } from '../render/wave.js';

// What Free covers and what needs Pro, in one place.
// Free: one picture, Bars or Classic wave in white, 3 videos a day.
// Pro: unlimited videos, slideshow up to 10 photos, all waves and colours.
// Anyone can try Pro looks in the preview; they go into a video with Pro.

export function proFeaturesUsed(choices, photoCount) {
  const used = [];
  if (photoCount > 1) used.push('slideshow');
  if (choices.wave && !FREE_WAVES.includes(choices.waveStyle)) used.push('wave style');
  if (choices.wave && choices.theme !== 'white') used.push('wave colour');
  return used;
}
