// Keeps the song, pictures and choices in this browser while the buyer is
// on CHIP's payment page, so they come back to their work, not a blank page.
// Uses IndexedDB (stays on this device). Cleared once restored.

const DB = 'optirender';
const STORE = 'work';

function open() {
  return new Promise((ok, fail) => {
    const req = indexedDB.open(DB, 1);
    req.onupgradeneeded = () => req.result.createObjectStore(STORE);
    req.onsuccess = () => ok(req.result);
    req.onerror = () => fail(req.error);
  });
}

async function run(mode, fn) {
  const db = await open();
  return new Promise((ok, fail) => {
    const tx = db.transaction(STORE, mode);
    const req = fn(tx.objectStore(STORE));
    tx.oncomplete = () => ok(req?.result);
    tx.onerror = () => fail(tx.error);
  });
}

export async function saveWork({ songFile, coverFiles, choices, step }) {
  try {
    await run('readwrite', (s) => s.put({ songFile, coverFiles, choices, step, at: Date.now() }, 'current'));
  } catch {} // private browsing etc.: the payment still works
}

/** The saved work (if saved in the last hour), then forgets it. */
export async function takeWork() {
  try {
    const w = await run('readonly', (s) => s.get('current'));
    await run('readwrite', (s) => s.delete('current'));
    return w && Date.now() - w.at < 60 * 60 * 1000 ? w : null;
  } catch {
    return null;
  }
}
