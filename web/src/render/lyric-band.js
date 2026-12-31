// The strip of the frame where lyrics sit, same rule as main_command.dart.
export const LYRIC_MARGIN = 0.025;

export function lyricBand(frameHeight, { aboveWaveform, position = 'bottom' }) {
  let h = Math.round(frameHeight * 0.26);
  if (h % 2) h += 1;
  let top;
  if (position === 'top') top = frameHeight * 0.05;
  else if (position === 'middle') top = (frameHeight - h) / 2;
  // Text ends at 74% of the height (88% without a wave).
  else top = frameHeight * ((aboveWaveform ? 0.74 : 0.88) + LYRIC_MARGIN) - h;
  return { top: Math.min(Math.max(0, Math.round(top)), frameHeight - h), height: h };
}
