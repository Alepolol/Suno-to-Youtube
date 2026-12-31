// The progress bar and its words while a video is being made.
export function showProgress(el, fraction, startedAt) {
  const pct = Math.round(fraction * 100);
  el.bar.style.width = `${pct}%`;
  let text = `Making your video ${pct}%`;
  const spent = (performance.now() - startedAt) / 1000;
  if (fraction > 0.05) {
    const left = Math.max(0, Math.round((spent / fraction) * (1 - fraction)));
    text += left >= 60 ? `, about ${Math.ceil(left / 60)} min left` : `, about ${left} s left`;
  }
  el.progressText.textContent = text;
}
