// Wave colours. Two colours = a left-to-right gradient. "white" is free;
// the rest are Pro, like the Android app's colour themes.
export const THEMES = {
  white: { label: 'White', colors: ['#ffffff'] },
  gold: { label: 'Gold', colors: ['#ffd166', '#ffb703'] },
  sunset: { label: 'Sunset', colors: ['#ff7a00', '#ff0033'] },
  ocean: { label: 'Ocean', colors: ['#00c6ff', '#0072ff'] },
  neon: { label: 'Neon pink', colors: ['#ff4ecd', '#a020f0'] },
  lime: { label: 'Lime', colors: ['#b8ff3c', '#2bd96b'] },
  ice: { label: 'Ice', colors: ['#e0f7ff', '#8fd3fe'] },
  fire: { label: 'Fire', colors: ['#ffe066', '#ff3d00'] },
};

/** A fill for the wave: a flat colour or a gradient across the width. */
export function waveFill(ctx, themeKey, width) {
  const c = (THEMES[themeKey] ?? THEMES.white).colors;
  if (c.length === 1) return c[0];
  const g = ctx.createLinearGradient(0, 0, width, 0);
  g.addColorStop(0, c[0]);
  g.addColorStop(1, c[1]);
  return g;
}
