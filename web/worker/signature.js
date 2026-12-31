// Checks that a callback really came from CHIP: the X-Signature header is
// an RSA (PKCS#1 v1.5, SHA-256) signature of the exact body bytes.
import { publicKey } from './chip.js';

let cachedKey = null;

function pemToBytes(pem) {
  const b64 = pem.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  return Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
}

async function key(env) {
  if (cachedKey) return cachedKey;
  const pem = env.CHIP_PUBLIC_KEY || (await publicKey(env));
  cachedKey = await crypto.subtle.importKey(
    'spki', pemToBytes(pem), { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify'],
  );
  return cachedKey;
}

export async function isFromChip(env, bodyBytes, signatureB64) {
  if (!signatureB64) return false;
  try {
    const sig = Uint8Array.from(atob(signatureB64), (c) => c.charCodeAt(0));
    return await crypto.subtle.verify('RSASSA-PKCS1-v1_5', await key(env), sig, bodyBytes);
  } catch {
    return false;
  }
}
