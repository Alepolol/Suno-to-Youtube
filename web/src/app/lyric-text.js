// Turns pasted lyrics into on-screen lines, and taps into timed lines.
// Same rules as the Android app (lib/utils/lyric_text.dart).

/** Drops [Verse 1] tags, (notes) and empty lines. */
export function lyricLinesFrom(pasted) {
  return (pasted || '')
    .split('\n')
    .map((l) => l.replace(/\[[^\]]*\]|\([^)]*\)/g, '').replace(/\s+/g, ' ').trim())
    .filter(Boolean);
}

/**
 * Each line shows from its tap until the next tap, but never more than
 * [maxShow] seconds, so it doesn't hang through a long instrumental.
 */
export function timeLines(lines, starts, { lastEnd, maxShow = 10 }) {
  const out = [];
  for (let i = 0; i < starts.length && i < lines.length; i++) {
    const start = starts[i];
    const next = i + 1 < starts.length ? starts[i + 1] : lastEnd;
    const end = next - start > maxShow ? start + maxShow : next;
    if (end > start) out.push({ text: lines[i], start, end });
  }
  return out;
}
