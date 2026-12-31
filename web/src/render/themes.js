// Colour themes, the same 11 as the Android app (lib/models/style/color_theme.dart).
// wave: one colour, or two for a left-to-right gradient. accent: the
// artist line on the title card. "white" (Classic) is free; the rest Pro.
export const THEMES = {
  white: { label: 'Classic', accent: '#ffd54f', wave: ['#ffffff'] },
  suno: { label: 'Ember Red', accent: '#ff7a00', wave: ['#ff7a00', '#ff0033'] },
  sunset: { label: 'Sunset', accent: '#ff4081', wave: ['#ff4081', '#ffab40'] },
  ocean: { label: 'Ocean', accent: '#18ffff', wave: ['#18ffff', '#2979ff'] },
  neon: { label: 'Neon', accent: '#76ff03', wave: ['#76ff03', '#00e5ff'] },
  gold: { label: 'Gold', accent: '#ffc400', wave: ['#ffd740', '#ff9100'] },
  candy: { label: 'Candy', accent: '#ea80fc', wave: ['#ff80ab', '#8c9eff'] },
  mono: { label: 'Ink', accent: '#ffffff', wave: ['#ffffff'] },
  retro: { label: 'Retro', accent: '#ff2e93', wave: ['#00f0ff', '#ff2e93'] },
  forest: { label: 'Forest', accent: '#9ccc65', wave: ['#c5e1a5', '#2e7d32'] },
  fire: { label: 'Fire', accent: '#ff3d00', wave: ['#ffea00', '#d50000'] },
};

export const FREE_THEME = 'white';

/** A fill for the wave: a flat colour or a gradient across the width. */
export function waveFill(ctx, themeKey, width) {
  const c = (THEMES[themeKey] ?? THEMES.white).wave;
  if (c.length === 1) return c[0];
  const g = ctx.createLinearGradient(0, 0, width, 0);
  g.addColorStop(0, c[0]);
  g.addColorStop(1, c[1]);
  return g;
}

/** CSS for a small colour swatch on the picker. */
export const swatch = (key) => {
  const c = THEMES[key].wave;
  return c.length === 1 ? c[0] : `linear-gradient(90deg, ${c[0]}, ${c[1]})`;
};
