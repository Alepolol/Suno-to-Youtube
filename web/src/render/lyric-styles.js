// The lyric style parts, same names and order as the Android app
// (lib/models/style/lyric_font.dart, lyric_effect.dart, lyric_motion.dart,
// text_position.dart). Font files are in public/fonts.

export const FONTS = {
  clean: { label: 'Clean', family: 'Poppins', scale: 1.0, weight: 800 },
  poster: { label: 'Poster', family: 'BebasNeue', scale: 1.3, upper: true },
  bold: { label: 'Bold', family: 'Anton', scale: 1.1, upper: true },
  script: { label: 'Script', family: 'Pacifico', scale: 1.05 },
  marker: { label: 'Marker', family: 'PermanentMarker', scale: 1.0 },
  comic: { label: 'Comic', family: 'Bangers', scale: 1.2, upper: true },
  retro: { label: 'Retro', family: 'Righteous', scale: 1.05 },
  typewriter: { label: 'Typewriter', family: 'SpecialElite', scale: 1.1 },
  serif: { label: 'Serif', family: 'DMSerifDisplay', scale: 1.1 },
  neon: { label: 'Neon', family: 'Monoton', scale: 0.75, upper: true },
  groovy: { label: 'Groovy', family: 'Lobster', scale: 1.05 },
  pixel: { label: 'Pixel', family: 'PressStart2P', scale: 0.62 },
  elegant: { label: 'Elegant', family: 'AbrilFatface', scale: 1.0 },
  street: { label: 'Street', family: 'Bungee', scale: 0.85, upper: true },
  playful: { label: 'Playful', family: 'LilitaOne', scale: 1.1 },
  brush: { label: 'Brush', family: 'CaveatBrush', scale: 1.2 },
  chunky: { label: 'Chunky', family: 'RubikMonoOne', scale: 0.78, upper: true },
};

export const EFFECTS = { shadow: 'Shadow', outline: 'Outline', glow: 'Glow', box: 'Box', gradient: 'Gradient' };

export const MOTIONS = {
  none: 'Still', fade: 'Fade', slideUp: 'Slide up', pop: 'Pop', typewriter: 'Type', karaoke: 'Karaoke', kinetic: 'Word by word',
};

export const POSITIONS = { top: 'Top', middle: 'Middle', bottom: 'Bottom' };

/** CSS font string for canvas text. */
export const fontCss = (key, size) => {
  const f = FONTS[key] ?? FONTS.clean;
  return `${f.weight ?? 400} ${Math.round(size)}px ${f.family}, system-ui, sans-serif`;
};

/** Makes sure a font file is loaded before the canvas draws with it. */
export async function loadFont(key) {
  try {
    await document.fonts.load(fontCss(key, 40));
  } catch {} // falls back to the system font
}
