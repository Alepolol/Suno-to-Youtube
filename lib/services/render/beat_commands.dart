import 'dart:math' as math;

import '../../models/style/beat_style.dart';
import 'beat_finder.dart';

/// Turns the beats into FFmpeg instructions, so the picture moves with the
/// music without drawing every frame ourselves.
///
/// How it works: three small filters sit on the picture. "scale@beat" makes
/// it bigger (pulse), "crop@beat" moves it (shake) and "hue@beat" brightens
/// it (flash). FFmpeg's "sendcmd" reads a timetable we write, and on each
/// hit gives a filter a new formula that jumps up at that moment and dies
/// away fast. So FFmpeg only gets a new instruction a few times a second,
/// and the work per frame stays tiny. Tested with FFmpeg 6.1.
///
/// The numbers match the web version (web/src/render/beat-fx.js).

/// The slow "Moving picture" zoom, folded in when both are on.
String _base({required bool zoom, required BeatStyle style}) {
  final z = zoom ? '(1.05+0.05*sin(2*PI*t/16))' : '1';
  // Shake works on a picture 4% bigger, so the jolt never shows an edge.
  return style == BeatStyle.shake ? '$z*1.04' : z;
}

String _n(double v) => v.toStringAsFixed(3);

/// A hit at [at] of strength [size]: full at [at], fading over [fade] seconds.
/// abs() keeps it small when FFmpeg checks the formula before [at].
String _hit(double at, double size, double fade) => '${_n(size)}*exp(-abs(t-${_n(at)})/$fade)';

/// The filter chain to put on the picture, from [input] to [output].
String beatFilter({
  required String input,
  required String output,
  required String commandsPath,
  required int width,
  required int height,
  required BeatStyle style,
  required bool zoom,
}) {
  final parts = [
    "sendcmd=f='${commandsPath.replaceAll("'", "\\'")}'",
    "scale@beat=w='$width*${_base(zoom: zoom, style: style)}':h=-2:eval=frame:flags=bicubic",
    'crop@beat=$width:$height',
    if (style.flashes) 'hue@beat=b=0',
    'setsar=1',
  ];
  return '$input${parts.join(',')}$output';
}

/// The timetable for "sendcmd": one line per moment something changes.
String buildBeatCommands(Beats beats, BeatStyle style, {required int width, required bool zoom}) {
  final base = _base(zoom: zoom, style: style);
  final at = <double, List<String>>{};
  void add(double t, String command) => at.putIfAbsent(t, () => []).add(command);

  /// The latest drop at or before [t], if it's recent enough to still show.
  double? dropNear(double t, double within) {
    double? d;
    for (final x in beats.drops) {
      if (x <= t && t - x < within) d = x;
    }
    return d;
  }

  String dropPart(double? d, double amount, double fade) => d == null ? '' : '+${_n(amount)}*exp(-abs(t-${_n(d)})/$fade)';

  if (style.pulses) {
    for (var i = 0; i < beats.kicks.length; i++) {
      final t = beats.kicks[i];
      add(t, "scale@beat w '$width*$base*(1+0.045*${_hit(t, beats.kickSize[i], 0.12)}${dropPart(dropNear(t, 3), 0.1, 0.6)})'");
    }
    for (final d in beats.drops) {
      add(d, "scale@beat w '$width*$base*(1+${_hit(d, 0.1, 0.6)})'");
    }
  }
  if (style.flashes) {
    // hue's brightness: 1 unit lifts a mid-grey picture by about 10 levels
    // out of 255, so 12 units is about the same as the web's white flash.
    for (var i = 0; i < beats.snares.length; i++) {
      final t = beats.snares[i];
      add(t, "hue@beat b '12*(0.16*${_hit(t, beats.snareSize[i], 0.09)}${dropPart(dropNear(t, 2), 0.45, 0.35)})'");
    }
    for (final d in beats.drops) {
      add(d, "hue@beat b '12*${_hit(d, 0.45, 0.35)}'");
    }
  }
  if (style == BeatStyle.shake) {
    for (var i = 0; i < beats.kicks.length; i++) {
      final t = beats.kicks[i];
      // Each kick jolts in its own direction (the same every time).
      final a = i * 2.399; // golden angle
      final d = dropNear(t, 3);
      final power = '(0.012*${_hit(t, beats.kickSize[i], 0.12)}${dropPart(d, 0.025, 0.6)})';
      add(t, "crop@beat x '(iw-ow)/2+ow*${_n(math.cos(a))}*$power'");
      add(t, "crop@beat y '(ih-oh)/2+oh*${_n(math.sin(a))}*$power'");
    }
    for (final d in beats.drops) {
      add(d, "scale@beat w '$width*$base*(1+${_hit(d, 0.05, 0.6)})'");
    }
  }

  final times = at.keys.toList()..sort();
  return [for (final t in times) '${_n(t)} [enter] ${at[t]!.join(', ')};'].join('\n');
}
