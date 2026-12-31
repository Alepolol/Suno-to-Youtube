import { Input, BlobSource, ALL_FORMATS } from 'mediabunny';

// Suno puts the lyrics inside the song file (an ID3 lyrics frame in MP3,
// a lyrics tag in M4A). Reads them so the lyrics box fills itself in.
// Suno's own line timings (a subtitle track in newer M4A files) aren't
// read on the web yet, so lines are timed by tapping.
export async function readEmbeddedLyrics(file) {
  try {
    const input = new Input({ source: new BlobSource(file), formats: ALL_FORMATS });
    const tags = await input.getMetadataTags();
    const text = (tags.lyrics || '').replace(/\\n/g, '\n').trim();
    return text || null;
  } catch {
    return null;
  }
}
