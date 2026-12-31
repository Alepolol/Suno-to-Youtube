import 'dart:math' as math;
import 'dart:typed_data';

/// The beats in a song, so the picture can move with the music.
/// All times are in seconds from the start of the video.
class Beats {
  const Beats({required this.kicks, required this.kickSize, required this.snares, required this.snareSize, required this.drops});

  /// Low thumps (kick drum, bass hits) and how hard each one is (0.35 to 1).
  final List<double> kicks;
  final List<double> kickSize;

  /// Sharp high hits (snare, claps) and how hard each one is.
  final List<double> snares;
  final List<double> snareSize;

  /// Moments the song suddenly gets much louder after a quieter part.
  final List<double> drops;
}

/// Finds the beats in mono sound [samples]. A port of the web version
/// (web/src/render/beats.js), so both find the same hits. No AI and no
/// internet: it just looks for sudden jumps in loudness, in the low end
/// (kicks) and the high end (snares), plus big jumps in overall loudness
/// (drops). Takes well under a second for a 4-minute song at 11 kHz.
Beats findBeats(Float32List samples, int sampleRate) {
  // Frames of about 11 ms, like the web (512 samples at 48 kHz).
  final hop = math.max(1, (sampleRate * 512 / 48000).round());
  final fps = sampleRate / hop;
  final e = _bandEnergies(samples, sampleRate, hop);
  final kicks = _peaks(_rises(e.low), fps, 0.25);
  final snares = _peaks(_rises(e.high), fps, 0.18);
  return Beats(
    kicks: kicks.$1,
    kickSize: kicks.$2,
    snares: snares.$1,
    snareSize: snares.$2,
    drops: _drops(e.all, fps),
  );
}

({Float64List low, Float64List high, Float64List all}) _bandEnergies(Float32List s, int sampleRate, int hop) {
  final frames = s.length ~/ hop;
  final low = Float64List(frames), high = Float64List(frames), all = Float64List(frames);
  final aLow = 1 - math.exp(-2 * math.pi * 150 / sampleRate);
  final aMid = 1 - math.exp(-2 * math.pi * 1500 / sampleRate);
  var lp = 0.0, mp = 0.0;
  for (var f = 0; f < frames; f++) {
    var el = 0.0, eh = 0.0, ea = 0.0;
    final end = (f + 1) * hop;
    for (var i = f * hop; i < end; i++) {
      final x = s[i];
      lp += aLow * (x - lp); // low end only (below ~150 Hz)
      mp += aMid * (x - mp);
      final h = x - mp; // high end only (above ~1.5 kHz)
      el += lp * lp;
      eh += h * h;
      ea += x * x;
    }
    low[f] = el / hop;
    high[f] = eh / hop;
    all[f] = ea / hop;
  }
  return (low: low, high: high, all: all);
}

/// How sharply each frame gets louder (only rises count).
Float64List _rises(Float64List energy) {
  final out = Float64List(energy.length);
  if (energy.isEmpty) return out;
  var prev = math.log(1 + energy[0] * 1000);
  for (var i = 1; i < energy.length; i++) {
    final c = math.log(1 + energy[i] * 1000);
    out[i] = math.max(0, c - prev);
    prev = c;
  }
  return out;
}

/// Peaks that stand out from the half second around them.
(List<double>, List<double>) _peaks(Float64List rise, double fps, double minGap) {
  final half = (fps * 0.4).round();
  final near = (fps * 0.05).round();
  final gap = (fps * minGap).round();
  final prefix = Float64List(rise.length + 1);
  for (var i = 0; i < rise.length; i++) {
    prefix[i + 1] = prefix[i] + rise[i];
  }
  final times = <double>[], sizes = <double>[];
  var last = -1 << 30;
  for (var i = 0; i < rise.length; i++) {
    final from = math.max(0, i - half), to = math.min(rise.length, i + half);
    final mean = (prefix[to] - prefix[from]) / (to - from);
    final v = rise[i];
    if (v < mean * 1.6 + 0.02 || i - last < gap) continue;
    var top = true;
    for (var k = math.max(0, i - near); k <= math.min(rise.length - 1, i + near); k++) {
      if (rise[k] > v) {
        top = false;
        break;
      }
    }
    if (!top) continue;
    times.add(i / fps);
    sizes.add(v);
    last = i;
  }
  // Hit strength measured against the song's own strong hits. Every hit
  // shows; louder ones show more.
  final sorted = [...sizes]..sort();
  final strong = sorted.isEmpty ? 1.0 : sorted[(sorted.length * 0.9).floor().clamp(0, sorted.length - 1)];
  return (times, [for (final s in sizes) math.min(1.0, 0.35 + 0.65 * s / (strong == 0 ? 1 : strong))]);
}

/// Jumps from quiet to loud, at least 15 seconds apart (6 at most).
List<double> _drops(Float64List all, double fps) {
  final sec = fps.round();
  if (sec <= 0) return const [];
  final perSec = <double>[];
  for (var i = 0; i + sec <= all.length; i += sec) {
    var s = 0.0;
    for (var k = i; k < i + sec; k++) {
      s += all[k];
    }
    perSec.add(s / sec);
  }
  if (perSec.isEmpty) return const [];
  final loudest = math.max(perSec.reduce(math.max), 1e-9);
  double avg(int a, int b) {
    var s = 0.0;
    for (var k = a; k < b; k++) {
      s += perSec[k];
    }
    return s / (b - a);
  }

  final drops = <int>[];
  for (var i = 4; i + 2 <= perSec.length; i++) {
    final before = avg(i - 4, i), after = avg(i, i + 2);
    if (after > before * 2.5 && after > loudest * 0.35 && (drops.isEmpty || i - drops.last >= 15)) drops.add(i);
  }
  // Land on the first big hit around the jump: the first frame that gets
  // to half of the loudest frame nearby.
  return [
    for (final s in drops.take(6))
      () {
        final from = math.max(0, (s - 1) * sec), to = math.min(all.length, (s + 2) * sec);
        var top = 0.0;
        for (var k = from; k < to; k++) {
          top = math.max(top, all[k]);
        }
        var k = from;
        while (k < to - 1 && all[k] < top * 0.5) {
          k++;
        }
        return k / fps;
      }(),
  ];
}
