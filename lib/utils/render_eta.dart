/// Guesses how long a render has left, from how fast the progress bar moves.
///
/// Two guesses, used in turn:
/// 1. From the very start ([start]), a rough one from the whole bar's speed.
///    The short steps before the main stage (framing, drawing lyrics) don't
///    move at the same speed as the main stage, so this one is rough.
/// 2. Once the main stage ("Making your video") has run a few seconds
///    ([startStage]), a sharper one timed on that stage alone takes over.
/// The guess is smoothed so it doesn't jump when the second one takes over.
class RenderEta {
  RenderEta({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  DateTime? _start;
  double _startP = 0;
  double _lastP = 0;
  DateTime? _t0;
  double _p0 = 0;
  double? _smooth;

  /// Call when the render starts.
  void start() {
    _start = _clock();
    _startP = 0;
    _lastP = 0;
    _t0 = null;
    _smooth = null;
  }

  /// Call when the main stage starts.
  void startStage(double progress) {
    _t0 = _clock();
    _p0 = progress;
  }

  /// Seconds left, or null for the first few seconds.
  double? secondsLeft(double progress) {
    final raw = _fromStage(progress) ?? _fromStart(progress);
    if (raw == null) return null;
    // Lean on the old guess so it moves smoothly instead of jumping.
    final s = _smooth == null ? raw : _smooth! * 0.7 + raw * 0.3;
    _smooth = s;
    return s;
  }

  double? _fromStage(double progress) => _guess(_t0, _p0, progress);

  double? _fromStart(double progress) {
    // An album's join step runs its own 0-3% before the bar starts again
    // at 0, so if the bar goes backwards, time from there instead.
    if (progress < _lastP) {
      _start = _clock();
      _startP = progress;
    }
    _lastP = progress;
    return _guess(_start, _startP, progress);
  }

  double? _guess(DateTime? t0, double p0, double progress) {
    if (t0 == null) return null;
    final elapsed = _clock().difference(t0).inMilliseconds / 1000;
    final done = progress - p0;
    if (elapsed < 3 || done < 0.01) return null;
    return elapsed / done * (1 - progress);
  }

  /// "About 2 min left", "About 40s left", or null.
  String? label(double progress) {
    final s = secondsLeft(progress);
    return s == null ? null : formatLeft(s);
  }
}

/// Shown until there's enough to make the first guess.
const etaWorkingOut = 'Working out time left';

/// Friendly rounded time: under a minute in 10s steps, then whole minutes.
String formatLeft(double seconds) {
  if (seconds < 10) return 'Almost done';
  if (seconds < 60) return 'About ${(seconds / 10).ceil() * 10}s left';
  final m = (seconds / 60).round();
  return 'About $m min left';
}
