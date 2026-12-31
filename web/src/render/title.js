// The title card: song name big, artist under it, for the first 4 seconds.
// "Song - Artist" is split at the dash, like the Android app.

export const TITLE_SECONDS = 4;

function split(title) {
  const i = title.indexOf(' - ');
  if (i < 0) return { song: title.trim(), artist: '' };
  return { song: title.slice(0, i).trim(), artist: title.slice(i + 3).trim() };
}

/** How visible the card is at time [t]: fades in, stays, fades out. */
export function titleAlpha(t) {
  if (t < 0.3 || t > TITLE_SECONDS) return 0;
  if (t < 0.9) return (t - 0.3) / 0.6;
  if (t > TITLE_SECONDS - 0.6) return (TITLE_SECONDS - t) / 0.6;
  return 1;
}

export function drawTitle(ctx, { title, width, height, t, accent = '#ffd54f' }) {
  const a = titleAlpha(t);
  const { song, artist } = split(title || '');
  if (a <= 0 || !song) return;
  const base = Math.min(width, height);
  ctx.save();
  ctx.globalAlpha = a;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.shadowColor = 'rgba(0,0,0,0.8)';
  ctx.shadowBlur = base * 0.03;
  ctx.fillStyle = '#ffffff';
  ctx.font = `800 ${Math.round(base * 0.085)}px Poppins, system-ui, sans-serif`;
  ctx.fillText(song.toUpperCase(), width / 2, height * 0.3, width * 0.86);
  if (artist) {
    ctx.fillStyle = accent;
    ctx.font = `600 ${Math.round(base * 0.045)}px Poppins, system-ui, sans-serif`;
    ctx.fillText(artist.toUpperCase(), width / 2, height * 0.3 + base * 0.09, width * 0.86);
  }
  ctx.restore();
}
