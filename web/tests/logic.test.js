// Quick checks of the parts that need no browser: run with `node --test tests/`.
import test from 'node:test';
import assert from 'node:assert/strict';
import { frameSize } from '../src/render/shapes.js';
import { videoBitrate } from '../src/render/bitrate.js';
import { titleAlpha, TITLE_SECONDS } from '../src/render/title.js';

test('fixed shapes keep their size', () => {
  assert.deepEqual(frameSize('landscape', 500, 500), { width: 1920, height: 1080 });
  assert.deepEqual(frameSize('portrait', 500, 500), { width: 1080, height: 1920 });
});

test('"Same as photo" makes the long side 1920 and keeps sizes even', () => {
  assert.deepEqual(frameSize('original', 3000, 3000), { width: 1920, height: 1920 });
  assert.deepEqual(frameSize('original', 1000, 1333), { width: 1440, height: 1920 });
  const s = frameSize('original', 1001, 777);
  assert.equal(s.width % 2 + s.height % 2, 0);
});

test('bitrate follows the Android rule', () => {
  assert.equal(videoBitrate({ width: 1920, height: 1080, moving: true }), 5_000_000);
  assert.equal(videoBitrate({ width: 1920, height: 1080, moving: false }), 2_000_000);
});

test('title card fades in and out within 4 seconds', () => {
  assert.equal(titleAlpha(0), 0);
  assert.equal(titleAlpha(2), 1);
  assert.equal(titleAlpha(TITLE_SECONDS + 0.1), 0);
});

import { proFeaturesUsed } from '../src/app/pro-rules.js';

test('free covers one picture with the Classic wave and colours', () => {
  const base = { wave: true, waveStyle: 'classic', theme: 'white' };
  assert.deepEqual(proFeaturesUsed(base, 1), []);
  assert.deepEqual(proFeaturesUsed({ ...base, waveStyle: 'led', theme: 'gold' }, 3), ['slideshow', 'wave style', 'colours']);
  // With the wave off, its style and colour don't matter.
  assert.deepEqual(proFeaturesUsed({ ...base, wave: false, waveStyle: 'led', theme: 'gold' }, 1), []);
});

import { sizesToTry } from '../src/render/encode-size.js';

test('sizes to try keep the shape and go down from full size', () => {
  const s = sizesToTry(1920, 1920);
  assert.deepEqual(s[0], { width: 1920, height: 1920 });
  assert.ok(s.some((x) => x.width === 1440 && x.height === 1440));
  for (const x of s) assert.equal(x.width % 2 + x.height % 2, 0);
  assert.deepEqual(sizesToTry(1920, 1080)[1], { width: 1600, height: 900 });
});

import { planMotion, stateAt, resolveWordOffsets } from '../src/render/lyric-motion.js';
import { lyricLinesFrom, timeLines } from '../src/app/lyric-text.js';

test('lyric plans always add up to the line length', () => {
  for (const m of ['none', 'fade', 'slideUp', 'pop', 'typewriter', 'karaoke', 'kinetic']) {
    const plan = planMotion(m, 'three in the morning phone light on my face', 3.2);
    const total = plan.reduce((a, f) => a + f.duration, 0);
    assert.ok(Math.abs(total - 3.2) < 1e-6, `${m} adds up to ${total}`);
  }
  assert.equal(stateAt(planMotion('fade', 'hello world', 3), 0).alpha, 0.2);
  assert.equal(resolveWordOffsets('a bb ccc', null, 2).length, 3);
});

test('pasted lyrics lose tags and notes; taps become timed lines', () => {
  assert.deepEqual(lyricLinesFrom('[Verse 1]\nFirst line (softly)\n\nSecond  line'), ['First line', 'Second line']);
  const t = timeLines(['a', 'b'], [5, 30], { lastEnd: 40 });
  assert.deepEqual(t, [{ text: 'a', start: 5, end: 15 }, { text: 'b', start: 30, end: 40 }]);
});

import { findBeats } from '../src/render/beats.js';
import { beatFx } from '../src/render/beat-fx.js';

test('finds kicks in a made-up song with a thump every half second', () => {
  const sr = 48000, secs = 30;
  const s = new Float32Array(sr * secs);
  for (let i = 0; i < s.length; i++) {
    const t = i / sr;
    const into = t % 0.5;
    const loud = t > 20 ? 1 : 0.15; // gets loud at 20 s: a drop
    s[i] = loud * (Math.exp(-into / 0.06) * Math.sin(2 * Math.PI * 60 * into) + 0.01 * Math.sin(i));
  }
  const b = findBeats(s, sr);
  assert.ok(b.kicks.length > 50 && b.kicks.length < 62, `kicks ${b.kicks.length}`);
  assert.ok(b.drops.length === 1 && Math.abs(b.drops[0] - 20) < 0.6, `drops ${[...b.drops]}`);
  const on = beatFx(b, 'pulse', b.kicks[10] + 0.01).scale;
  const off = beatFx(b, 'pulse', b.kicks[10] + 0.4).scale;
  assert.ok(on > off && on > 1.01, `pulse ${on} vs ${off}`);
});
