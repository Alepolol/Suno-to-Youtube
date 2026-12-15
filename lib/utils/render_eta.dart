/// Guesses how long a render has left, from how fast the progress bar moves.
///
/// Only the main stage ("Making your video") is timed: the short steps
/// before it (framing, drawing lyrics) run at a different speed and would
/// throw the guess off. Nothing is shown for the first few seconds, until
/// there's enough to go on, and the guess is smoothed so it doesn't jump.
class RenderEta {
  RenderEta({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  DateTime? _t0;
  double _p0 = 0;
  double? _smooth;

  /// Call when the main stage starts.
  void startStage(double progress) {
    _t0 = _clock();
    _p0 = progress;
    _smooth = null;
  }

  /// Seconds left, or null while it's too early to tell.
  double? secondsLeft(double progress) {
    final t0 = _t0;
    if (t0 == null) return null;
    final elapsed = _clock().difference(t0).inMilliseconds / 1000;
    final done = progress - _p0;
    if (elapsed < 3 || done < 0.02) return null;
    final raw = elapsed / done * (1 - progress);
    // Lean on the old guess so it moves smoothly instead of jumping.
    final s = _smooth == null ? raw : _smooth! * 0.7 + raw * 0.3;
    _smooth = s;
    return s;
  }

  /// "About 2 min left", "About 40s left", or null.
  String? label(double progress) {
    final s = secondsLeft(progress);
    return s == null ? null : formatLeft(s);
  }
}

/// Friendly rounded time: under a minute in 10s steps, then whole minutes.
String formatLeft(double seconds) {
  if (seconds < 10) return 'Almost done';
  if (seconds < 60) return 'About ${(seconds / 10).ceil() * 10}s left';
  final m = (seconds / 60).round();
  return 'About $m min left';
}
