// Tells our server that a step happened (see worker/counter.js). Sends the
// step's name only: no IDs, no cookies, nothing about the song or the person.

const seen = new Set();

function allowed() {
  if (navigator.webdriver) return false; // robots
  return !['localhost', '127.0.0.1'].includes(location.hostname);
}

/** Counts a step every time it happens. Never fails, never slows the page. */
export function count(event) {
  try {
    if (!allowed()) return;
    fetch('/api/count', {
      method: 'POST',
      body: JSON.stringify({ source: 'web', event }),
      credentials: 'omit',
      keepalive: true, // still sent if the page is closing (e.g. going to pay)
    }).catch(() => {});
  } catch {}
}

/** Counts a step once per visit, so changing a cover 5 times counts as 1. */
export function countOnce(event) {
  if (seen.has(event)) return;
  seen.add(event);
  count(event);
}
