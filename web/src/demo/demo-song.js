// A 16-second demo beat, made in code (no music file to download):
// 120 beats a minute. Bars 1 to 4 are soft (hi-hats and chords), then the
// song drops at 8 seconds with kick, snare and bass. Made so the demo can
// show off the wave, lyrics and beat effects with no song picked.

export const DEMO_SECONDS = 16;

export const DEMO_LYRICS = [
  { text: 'Headlights on an empty road', start: 4.0, end: 7.9 },
  { text: 'Here it comes', start: 8.0, end: 11.9 },
  { text: 'Make it a music video', start: 12.0, end: 15.8 },
];

/** Mono samples of the demo beat. */
export function makeDemoSong(sampleRate) {
  const n = Math.round(sampleRate * DEMO_SECONDS);
  const out = new Float32Array(n);
  const beat = 0.5;
  const chords = [[220, 261.6, 329.6], [174.6, 220, 261.6], [196, 246.9, 293.7], [164.8, 207.7, 246.9]];
  let seed = 7;
  const noise = () => ((seed = (seed * 16807) % 2147483647) / 2147483647) * 2 - 1;
  for (let i = 0; i < n; i++) {
    const t = i / sampleRate;
    const full = t >= 8;
    const inBeat = t % beat;
    const bar = Math.floor(t / 2) % 4;
    let v = 0;
    // Chords: soft pad, changes every bar.
    for (const f of chords[bar]) v += 0.05 * Math.sin(2 * Math.PI * f * t) * (full ? 0.8 : 1);
    // Hi-hat on every half beat.
    const hat = t % (beat / 2);
    v += 0.06 * noise() * Math.exp(-hat / 0.02);
    if (full) {
      // Kick: a thump that drops in pitch.
      v += 0.9 * Math.sin(2 * Math.PI * (50 + 90 * Math.exp(-inBeat / 0.03)) * inBeat) * Math.exp(-inBeat / 0.18);
      // Snare on beats 2 and 4.
      const two = t % (beat * 2);
      if (two >= beat) {
        const s = two - beat;
        v += 0.35 * noise() * Math.exp(-s / 0.07) + 0.2 * Math.sin(2 * Math.PI * 190 * s) * Math.exp(-s / 0.05);
      }
      // Bass on the chord's root, one octave down.
      v += 0.18 * Math.sin(2 * Math.PI * (chords[bar][0] / 2) * t) * (0.6 + 0.4 * Math.exp(-inBeat / 0.2));
    }
    out[i] = Math.max(-1, Math.min(1, v * 0.8));
  }
  return out;
}
