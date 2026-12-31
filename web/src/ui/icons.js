// The few icons the screens use (simple shapes, drawn here).
const P = {
  music: 'M12 3v10.6A4 4 0 1014 17V7h4V3z',
  image: 'M21 19V5a2 2 0 00-2-2H5a2 2 0 00-2 2v14a2 2 0 002 2h14a2 2 0 002-2zM8.5 13.5l2.5 3 3.5-4.5 4.5 6H5z',
  check: 'M9 16.2L4.8 12l-1.4 1.4L9 19 21 7l-1.4-1.4z',
  wave: 'M7 18h2V6H7zm4 4h2V2h-2zm-8-8h2v-4H3zm12 4h2V6h-2zm4-8v4h2v-4z',
  photos: 'M22 16V4a2 2 0 00-2-2H8a2 2 0 00-2 2v12a2 2 0 002 2h12a2 2 0 002-2zm-11-4l2 2.7 3-3.7 4 5H8zM2 6v14a2 2 0 002 2h14v-2H4V6z',
  zoom: 'M15 3l2.3 2.3-2.9 2.9 1.4 1.4 2.9-2.9L21 9V3zM3 9l2.3-2.3 2.9 2.9 1.4-1.4-2.9-2.9L9 3H3zm6 12l-2.3-2.3 2.9-2.9-1.4-1.4-2.9 2.9L3 15v6zm12-6l-2.3 2.3-2.9-2.9-1.4 1.4 2.9 2.9L15 21h6z',
  title: 'M5 4v3h5.5v12h3V7H19V4z',
  lock: 'M18 8h-1V6A5 5 0 007 6v2H6a2 2 0 00-2 2v10a2 2 0 002 2h12a2 2 0 002-2V10a2 2 0 00-2-2zm-6 9a2 2 0 110-4 2 2 0 010 4zm3.1-9H8.9V6a3.1 3.1 0 016.2 0z',
  play: 'M8 5v14l11-7z',
  pause: 'M6 19h4V5H6zm8-14v14h4V5z',
  add: 'M19 13h-6v6h-2v-6H5v-2h6V5h2v6h6z',
  beat: 'M12 2l2.4 6.6L21 9l-5.2 4.3L17.5 20 12 16.3 6.5 20l1.7-6.7L3 9l6.6-.4z',
  lyrics: 'M3 5h12v2H3zm0 4h12v2H3zm0 4h8v2H3zm14-8v8.2A3 3 0 1019 16V7h3V5z',
  tap: 'M9 11.2V7.5a2.5 2.5 0 015 0v3.7a4.5 4.5 0 10-5 0zM18.8 15.5l-4.5-2.2a1 1 0 00-.4-.1H13V7.5a1.5 1.5 0 00-3 0v10.7l-3.4-.7-.8.8L11 23h7.5l1.4-6.2a1.5 1.5 0 00-1.1-1.3z',
  undo: 'M12.5 8A9 9 0 006.6 10.2L3 6.6V15.6h9l-3.6-3.6A7 7 0 0119.6 15l2.4-.8A9.5 9.5 0 0012.5 8z',
};

export const icon = (name) => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${P[name]}"/></svg>`;

/** Fills every element with data-icon="name" with its icon. */
export function drawIcons(root = document) {
  for (const el of root.querySelectorAll('[data-icon]')) el.innerHTML = icon(el.dataset.icon);
}
