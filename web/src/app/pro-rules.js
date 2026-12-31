import { FREE_WAVES } from '../render/wave.js';
import { FREE_THEME } from '../render/themes.js';

// What Free covers and what needs Pro, in one place.
// Free: one picture, Classic wave in Classic colours, 3 videos a day (like the app).
// Pro: unlimited videos, lyrics, beat effects, slideshow up to 10 photos, moving picture, all waves and colours.
// Anyone can try Pro looks in the preview; they go into a video with Pro.

export function proFeaturesUsed(choices, photoCount) {
  const used = [];
  if (photoCount > 1) used.push('slideshow');
  if (choices.zoom) used.push('moving picture');
  if (choices.lyrics?.length) used.push('lyrics');
  if (choices.beat) used.push('beat effects');
  if (choices.wave && !FREE_WAVES.includes(choices.waveStyle)) used.push('wave style');
  if ((choices.wave || choices.lyrics?.length) && choices.theme !== FREE_THEME) used.push('colours');
  return used;
}
