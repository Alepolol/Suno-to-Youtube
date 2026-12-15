import 'dart:math' as math;

/// Fixes HDR phone videos, which otherwise come out grey and washed out.
///
/// Newer phones record HDR by default (Samsung: "HDR10"/PQ, iPhone: HLG).
/// Our FFmpeg build can't convert HDR properly, but it CAN apply a colour
/// lookup table (a ".cube" file: for every colour, the colour to use instead).
/// This file calculates that table with the standard HDR maths:
///   1. HDR signal -> real brightness in nits (PQ or HLG curve)
///   2. squeeze very bright highlights down so they fit a normal screen
///   3. HDR colours (BT.2020) -> normal video colours (BT.709)
///   4. back to a normal video signal
/// It's pure maths with no phone features, so it's tested on a computer.
enum HdrKind { pq, hlg }

/// Which kind of HDR a video is, from FFprobe's "color_transfer", or null
/// for a normal (SDR) video.
HdrKind? hdrKindOf(String? colorTransfer) => switch (colorTransfer) {
      'smpte2084' => HdrKind.pq,
      'arib-std-b67' => HdrKind.hlg,
      _ => null,
    };

/// Brightness of normal "paper white" in HDR video (ITU-R BT.2408).
const _refWhite = 203.0;

/// Builds the lookup table as .cube text. [size] points per colour channel.
String buildHdrCube(HdrKind kind, {int size = 33}) {
  final b = StringBuffer()
    ..writeln('TITLE "Suno to YouTube HDR fix"')
    ..writeln('LUT_3D_SIZE $size');
  // .cube order: red changes fastest, then green, then blue.
  for (var bi = 0; bi < size; bi++) {
    for (var gi = 0; gi < size; gi++) {
      for (var ri = 0; ri < size; ri++) {
        final o = hdrToSdr(kind, ri / (size - 1), gi / (size - 1), bi / (size - 1));
        b.writeln('${o.$1.toStringAsFixed(5)} ${o.$2.toStringAsFixed(5)} ${o.$3.toStringAsFixed(5)}');
      }
    }
  }
  return b.toString();
}

/// One HDR colour (0..1 signal, BT.2020) -> one normal colour (0..1, BT.709).
(double, double, double) hdrToSdr(HdrKind kind, double r, double g, double b) {
  // 1. Signal -> brightness in nits.
  var (lr, lg, lb) = kind == HdrKind.pq ? (_pqToNits(r), _pqToNits(g), _pqToNits(b)) : _hlgToNits(r, g, b);
  // Relative to paper white (1.0 = normal white).
  lr /= _refWhite;
  lg /= _refWhite;
  lb /= _refWhite;

  // 2. Squeeze highlights, by brightness so colours keep their hue.
  final y = 0.2627 * lr + 0.6780 * lg + 0.0593 * lb;
  if (y > 1e-6) {
    final k = _rollOff(y) / y;
    lr *= k;
    lg *= k;
    lb *= k;
  }

  // 3. BT.2020 colours -> BT.709 colours (standard matrix).
  var r7 = 1.6605 * lr - 0.5876 * lg - 0.0728 * lb;
  var g7 = -0.1246 * lr + 1.1329 * lg - 0.0083 * lb;
  var b7 = -0.0182 * lr - 0.1006 * lg + 1.1187 * lb;
  r7 = r7.clamp(0.0, 1.0);
  g7 = g7.clamp(0.0, 1.0);
  b7 = b7.clamp(0.0, 1.0);

  // 4. Brightness -> normal video signal.
  return (_bt709Oetf(r7), _bt709Oetf(g7), _bt709Oetf(b7));
}

/// Leaves normal brightness alone (up to 75% of white) and gently bends
/// anything brighter so it approaches, but never passes, full white.
double _rollOff(double x) {
  const knee = 0.75;
  if (x <= knee) return x;
  return knee + (1 - knee) * (1 - math.exp(-(x - knee) / (1 - knee)));
}

/// PQ (SMPTE ST 2084) signal -> nits.
double _pqToNits(double e) {
  const m1 = 2610 / 16384, m2 = 2523 / 4096 * 128;
  const c1 = 3424 / 4096, c2 = 2413 / 4096 * 32, c3 = 2392 / 4096 * 32;
  final p = math.pow(e.clamp(0.0, 1.0), 1 / m2).toDouble();
  final v = math.max(p - c1, 0) / (c2 - c3 * p);
  return 10000 * math.pow(v, 1 / m1).toDouble();
}

/// HLG (ARIB STD-B67) signal -> nits on a 1000-nit screen (with the
/// standard "system gamma" applied, so it looks as the camera intended).
(double, double, double) _hlgToNits(double r, double g, double b) {
  double inv(double e) {
    const a = 0.17883277, bb = 0.28466892, c = 0.55991073;
    e = e.clamp(0.0, 1.0);
    return e <= 0.5 ? e * e / 3 : (math.exp((e - c) / a) + bb) / 12;
  }

  final sr = inv(r), sg = inv(g), sb = inv(b);
  final ys = 0.2627 * sr + 0.6780 * sg + 0.0593 * sb;
  const peak = 1000.0, gamma = 1.2;
  final f = ys <= 0 ? 0.0 : peak * math.pow(ys, gamma - 1).toDouble();
  return (sr * f, sg * f, sb * f);
}

/// Linear light -> BT.709 video signal.
double _bt709Oetf(double l) => l < 0.018 ? 4.5 * l : 1.099 * math.pow(l, 0.45).toDouble() - 0.099;
