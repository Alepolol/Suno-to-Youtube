import {
  Output, Mp4OutputFormat, BufferTarget, CanvasSource, AudioBufferSource,
  Quality, getFirstEncodableVideoCodec, getFirstEncodableAudioCodec,
} from 'mediabunny';
import { drawFrame } from './draw-frame.js';
import { videoBitrate } from './bitrate.js';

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
  const { width, height, fps, audio } = job;
  const seconds = audio.duration;
  const moving = job.wave || job.zoom;
  const bitrate = videoBitrate({ width, height, moving });

  const format = new Mp4OutputFormat({ fastStart: 'in-memory' });
  const videoCodec = await getFirstEncodableVideoCodec(['avc'], { width, height, bitrate: new Quality(bitrate) });
  if (!videoCodec) throw new Error('This browser cannot make H.264 video. Please try Chrome or Edge.');
  const audioCodec = await getFirstEncodableAudioCodec(['aac', 'opus'], {
    numberOfChannels: audio.numberOfChannels, sampleRate: audio.sampleRate, quality: new Quality(256_000),
  });
  if (!audioCodec) throw new Error('This browser cannot encode the sound. Please try Chrome or Edge.');

  const output = new Output({ format, target: new BufferTarget() });
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d', { alpha: false });
  const video = new CanvasSource(canvas, { codec: videoCodec, quality: new Quality(bitrate), keyFrameInterval: 2 });
  const sound = new AudioBufferSource({ codec: audioCodec, quality: new Quality(256_000) });
  output.addVideoTrack(video, { frameRate: fps });
  output.addAudioTrack(sound);
  await output.start();

  try {
    // Sound and pictures are fed side by side, so neither waits on the other.
    const soundDone = sound.add(audio).then(() => sound.close());
    const total = Math.ceil(seconds * fps);
    for (let i = 0; i < total; i++) {
      if (signal?.aborted) throw new RenderCancelled('Stopped');
      const t = i / fps;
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
