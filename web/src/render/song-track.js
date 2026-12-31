import { Input, BlobSource, ALL_FORMATS, EncodedPacketSink, EncodedAudioPacketSource } from 'mediabunny';

// The song's sound goes into the video UNCHANGED when it's an MP3 or
// M4A/AAC file (like the Android app's "-c:a copy"): no quality loss, it's
// faster, and it needs no sound encoder, which matters on Safari, whose AAC
// encoder was broken until late 2026. Other files (WAV) are encoded instead.

const COPYABLE = ['mp3', 'aac'];

/**
 * Looks inside the song file. Returns a ready-to-use copy plan, or null
 * when the sound has to be encoded.
 */
export async function copyPlan(file) {
  try {
    const input = new Input({ source: new BlobSource(file), formats: ALL_FORMATS });
    const track = await input.getPrimaryAudioTrack();
    if (!track || !COPYABLE.includes(track.codec)) return null;
    const decoderConfig = await track.getDecoderConfig();
    if (!decoderConfig) return null;
    return {
      codec: track.codec,
      source: new EncodedAudioPacketSource(track.codec),
      /** Feeds every sound packet into the video, up to [seconds] long. */
      async feed(source, seconds) {
        let first = true;
        for await (const packet of new EncodedPacketSink(track).packets()) {
          if (packet.timestamp >= seconds) break;
          await source.add(packet, first ? { decoderConfig } : undefined);
          first = false;
        }
        source.close();
      },
    };
  } catch {
    return null; // unreadable here: fall back to encoding
  }
}
