import 'dart:math' as math;

import '../../models/style/lyric_motion.dart';

/// How one lyric picture should look at a moment of its animation.
class LyricFrameState {
  const LyricFrameState({this.alpha = 1, this.dy = 0, this.scale = 1, this.chars, this.sungWords});

  /// 0 = invisible, 1 = fully shown.
  final double alpha;

  /// Vertical shift, in font sizes (1.0 = one line height lower).
  final double dy;

  /// Size, 1.0 = normal.
  final double scale;

  /// Typewriter: how many letters are showing (null = all).
  final int? chars;

  /// Karaoke: how many words are lit up (null = not karaoke).
  final int? sungWords;

  static const full = LyricFrameState();
}

/// One picture in the animation: when it starts (seconds after the line
/// starts), how long it stays, and what it looks like.
class PlannedFrame {
  const PlannedFrame(this.offset, this.duration, this.state);
  final double offset;
  final double duration;
  final LyricFrameState state;
}

/// Splits one lyric line into a few pictures that, played in a row, make
/// the animation. Kept small (about 6 to 15 pictures per line) because
/// every picture has to be drawn on the phone.
///
/// The durations always add up to exactly [seconds].
List<PlannedFrame> planMotion(LyricMotion motion, String text, double seconds, {int fps = 20}) {
  final step = 1 / fps;
  final frames = <LyricFrameState>[];
  final durations = <double>[];

  void anim(List<LyricFrameState> states) {
    for (final s in states) {
      frames.add(s);
      durations.add(step);
    }
  }

  // Short lines get no exit animation, very short ones no animation at all.
  final roomy = seconds >= 0.9;
  if (motion == LyricMotion.none || seconds < 0.4) {
    return [PlannedFrame(0, seconds, motion == LyricMotion.karaoke ? LyricFrameState(sungWords: _words(text).length) : LyricFrameState.full)];
  }

  List<LyricFrameState> fadeOut() =>
      roomy ? const [LyricFrameState(alpha: 0.66), LyricFrameState(alpha: 0.33)] : const [];

  switch (motion) {
    case LyricMotion.none:
      break;
    case LyricMotion.fade:
      anim([for (final a in [0.2, 0.4, 0.6, 0.8]) LyricFrameState(alpha: a)]);
      frames.add(LyricFrameState.full);
      durations.add(-1); // hold: filled in below
      anim(fadeOut());
    case LyricMotion.slideUp:
      anim([
        for (final p in [0.2, 0.4, 0.6, 0.8]) LyricFrameState(alpha: p, dy: math.pow(1 - p, 2) * 0.8),
      ]);
      frames.add(LyricFrameState.full);
      durations.add(-1);
      anim(fadeOut());
    case LyricMotion.pop:
      anim(const [
        LyricFrameState(alpha: 0.6, scale: 0.5),
        LyricFrameState(scale: 0.8),
        LyricFrameState(scale: 1.08),
        LyricFrameState(scale: 1.02),
      ]);
      frames.add(LyricFrameState.full);
      durations.add(-1);
      anim(fadeOut());
    case LyricMotion.typewriter:
      final len = text.trim().length;
      final typeTime = math.min(1.0, seconds * 0.5);
      final steps = math.max(1, math.min(12, math.min(len, (typeTime / step).floor())));
      for (var i = 1; i <= steps; i++) {
        frames.add(LyricFrameState(chars: (len * i / steps).ceil()));
        durations.add(i == steps ? -1 : typeTime / steps);
      }
      anim(fadeOut());
    case LyricMotion.karaoke:
      // Light up word by word across the line. Longer words take longer.
      final words = _words(text);
      final n = math.min(words.length, 20);
      final singTime = seconds * 0.9;
      final weights = [for (var i = 0; i < n; i++) words[i].length + 2];
      final total = weights.fold<int>(0, (a, b) => a + b);
      for (var i = 0; i < n; i++) {
        frames.add(LyricFrameState(sungWords: i == n - 1 ? words.length : i + 1));
        durations.add(i == n - 1 ? -1 : singTime * weights[i] / total);
      }
  }

  // The "hold" picture gets whatever time is left over.
  final fixed = durations.where((d) => d > 0).fold<double>(0, (a, b) => a + b);
  final hold = math.max(step, seconds - fixed);
  final out = <PlannedFrame>[];
  var t = 0.0;
  for (var i = 0; i < frames.length; i++) {
    final d = durations[i] < 0 ? hold : durations[i];
    out.add(PlannedFrame(t, d, frames[i]));
    t += d;
  }
  // Squeeze if rounding pushed past the end of the line.
  if (t > seconds && t > 0) {
    final k = seconds / t;
    return [for (final f in out) PlannedFrame(f.offset * k, f.duration * k, f.state)];
  }
  return out;
}

List<String> _words(String text) => text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
