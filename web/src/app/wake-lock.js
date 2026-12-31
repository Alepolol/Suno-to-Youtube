// Keeps the screen on while a video is being made. Phones slow down or
// pause a tab when the screen turns off, which stops the render.
// Two ways, because not every browser allows the first one:
//  1. The browser's own "keep the screen on" (Wake Lock). The browser drops
//     it whenever you leave the tab, so it's asked for again when you come back.
//  2. A tiny silent video playing on a loop out of sight. Phones keep the
//     screen on while a video plays, so this works where 1 is refused
//     (older iPhones, some battery saver modes).

let lock = null;
let wanted = false;
let video = null;

async function askLock() {
  try {
    lock = await navigator.wakeLock?.request('screen');
  } catch {
    lock = null; // refused (battery saver, old browser): the video still helps
  }
}

function onVisible() {
  if (wanted && document.visibilityState === 'visible') {
    askLock();
    video?.play().catch(() => {});
  }
}

function startVideo() {
  if (!video) {
    video = document.createElement('video');
    video.src = '/keep-awake.mp4';
    video.muted = true;
    video.loop = true;
    video.playsInline = true;
    video.setAttribute('playsinline', '');
    video.setAttribute('aria-hidden', 'true');
    video.style.cssText = 'position:fixed;width:1px;height:1px;opacity:0.01;pointer-events:none;bottom:0;left:0';
    document.body.append(video);
  }
  video.play().catch(() => {});
}

/** True if the browser promised to keep the screen on. */
export const screenLocked = () => !!lock && !lock.released;

export async function keepScreenOn() {
  wanted = true;
  document.addEventListener('visibilitychange', onVisible);
  startVideo(); // start right away, while the tap that started the render still counts
  await askLock();
}

export async function letScreenSleep() {
  wanted = false;
  document.removeEventListener('visibilitychange', onVisible);
  video?.pause();
  try {
    await lock?.release();
  } catch {}
  lock = null;
}
