// Reads the song file into raw sound the browser can work with.

/** Decodes an MP3/WAV/M4A file into an AudioBuffer at 48 kHz. */
export async function decodeSong(file) {
  const bytes = await file.arrayBuffer();
  const ctx = new OfflineAudioContext(2, 1, 48000);
  return ctx.decodeAudioData(bytes);
}

/** One channel (left and right mixed), used to draw the wave. */
export function monoSamples(buffer) {
  const out = new Float32Array(buffer.length);
  for (let c = 0; c < buffer.numberOfChannels; c++) {
    const ch = buffer.getChannelData(c);
    for (let i = 0; i < ch.length; i++) out[i] += ch[i] / buffer.numberOfChannels;
  }
  return out;
}
