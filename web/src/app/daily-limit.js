// Free plan: 3 videos a day, counted only after a video is finished.
// Kept in this browser only, so it is a soft limit (clearing the
// browser's data resets it). A real account check comes with web Pro.

const KEY = 'optirender.daily';
export const FREE_PER_DAY = 3;

const today = () => new Date().toISOString().slice(0, 10);

function read() {
  try {
    const v = JSON.parse(localStorage.getItem(KEY) || '{}');
    return v.day === today() ? v.count : 0;
  } catch {
    return 0;
  }
}

export const videosLeftToday = () => Math.max(0, FREE_PER_DAY - read());

export function countOneVideo() {
  localStorage.setItem(KEY, JSON.stringify({ day: today(), count: read() + 1 }));
}
