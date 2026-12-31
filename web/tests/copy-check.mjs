// Manual check: copies an MP3/M4A's sound into an MP4 with no encoding.
// Usage: node tests/copy-check.mjs song.mp3 out.mp4   (then inspect out.mp4)
import { readFileSync, writeFileSync } from 'node:fs';
import { Output, Mp4OutputFormat, BufferTarget } from 'mediabunny';
import { copyPlan } from '../src/render/song-track.js';

const [, , inPath, outPath] = process.argv;
const file = new Blob([readFileSync(inPath)]);
const plan = await copyPlan(file);
if (!plan) throw new Error('Not copyable');
const output = new Output({ format: new Mp4OutputFormat({ fastStart: 'in-memory' }), target: new BufferTarget() });
output.addAudioTrack(plan.source);
await output.start();
await plan.feed(plan.source, 4);
await output.finalize();
writeFileSync(outPath, new Uint8Array(output.target.buffer));
console.log('copied', plan.codec);
