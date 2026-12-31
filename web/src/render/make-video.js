import {
  Output, Mp4OutputFormat, BufferTarget, CanvasSource, AudioBufferSource,
  Quality, getFirstEncodableAudioCodec,
} from 'mediabunny';
import { pickEncoding } from './encode-size.js';
import { copyPlan } from './song-track.js';
import { drawFrame } from './draw-frame.js';

// Builds the MP4 right in the browser. Nothing is uploaded anywhere:
// each frame is drawn on a canvas and handed to the browser's own video
// encoder (WebCodecs, usually the graphics chip), then packed into an MP4.

export class RenderCancelled extends Error {}

/**
 * @param job everything decided in the form (see app/job.js)
 * @param onProgress gets 0..1
 * @param signal an AbortSignal to stop it
 * @returns {Promise<Blob>} the finished MP4
 */
export async function makeVideo(job, { onProgress, signal }) {
  const { fps, audio } = job;
  const seconds = audio.duration;
  const moving = job.wave || job.zoom || !!job.beat || job.lyrics?.length > 0 || job.framedList.length > 1;
  // The biggest size and codec this device's encoder accepts.
  const enc = await pickEncoding(job.width, job.height, moving);
  if (!enc) throw new Error('This browser cannot make videos. Please update it, or try Chrome on a computer.');
  const { width, height, bitrate, codec: videoCodec } = enc;
  const scale = width / job.width;

  const format = new Mp4OutputFormat({ fastStart: 'in-memory' });
  const sound = await soundTrack(job);

  const output = new Output({ format, target: new BufferTarget() });
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d', { alpha: false });
  const video = new CanvasSource(canvas, { codec: videoCodec, quality: new Quality(bitrate), keyFrameInterval: 2 });
  output.addVideoTrack(video, { frameRate: fps });
  output.addAudioTrack(sound.source);
  await output.start();

  try {
    // Sound and pictures are fed side by side, so neither waits on the other.
    const soundDone = sound.feed(sound.source, seconds);
    const total = Math.ceil(seconds * fps);
    for (let i = 0; i < total; i++) {
      if (signal?.aborted) throw new RenderCancelled('Stopped');
      const t = i / fps;
      ctx.setTransform(scale, 0, 0, scale, 0, 0);
      drawFrame(ctx, job, t);
      await video.add(t, 1 / fps);
      if (i % 15 === 0) onProgress?.(i / total);
    }
    video.close();
    await soundDone;
    await output.finalize();
  } catch (e) {
    await output.cancel().catch(() => {});
    throw e;
  }
  onProgress?.(1);
  return new Blob([output.target.buffer], { type: 'video/mp4' });
}

/** The song's sound: copied as it is when possible, else encoded. */
async function soundTrack(job) {
  const copy = job.songFile ? await copyPlan(job.songFile) : null;
  if (copy) return copy;
  const { audio } = job;
  const codec = await getFirstEncodableAudioCodec(['aac', 'opus'], {
    numberOfChannels: audio.numberOfChannels, sampleRate: audio.sampleRate, quality: new Quality(256_000),
  });
  if (!codec) {
    throw new Error('This browser cannot convert this sound file. Please use the MP3 version of your song.');
  }
  return {
    codec,
    source: new AudioBufferSource({ codec, quality: new Quality(256_000) }),
    async feed(source) {
      await source.add(audio);
      source.close();
    },
  };
}
