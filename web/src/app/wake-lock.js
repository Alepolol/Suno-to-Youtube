// Keeps the screen on while a video is being made (phones throttle or pause
// a tab when the screen turns off).
let lock = null;

export async function keepScreenOn() {
  try {
    lock = await navigator.wakeLock?.request('screen');
  } catch {
    lock = null; // not allowed or not supported: carry on without it
  }
}

export async function letScreenSleep() {
  try {
    await lock?.release();
  } catch {}
  lock = null;
}
