import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Free users' taste of Pro: the first [starterVideos] Pro videos are free,
/// then 1 free Pro video every [weekly].
///
/// A "Pro video" is any video using a Pro extra (lyrics, sound wave,
/// slideshow or a style). Counts live on the phone only, so clearing the
/// app's data resets them. Fine at this size; stopping that would need
/// accounts and a server.
class ProTrial extends ChangeNotifier {
  ProTrial._();
  static final instance = ProTrial._();

  static const starterVideos = 3;
  static const weekly = Duration(days: 7);

  static const _starterKey = 'trial_starter_used';
  static const _weeklyKey = 'trial_weekly_last';

  /// Swappable clock, so tests can jump ahead a week.
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  int _starterUsed = 0;
  DateTime? _weeklyLast;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _starterUsed = prefs.getInt(_starterKey) ?? 0;
    final last = prefs.getString(_weeklyKey);
    _weeklyLast = last == null ? null : DateTime.tryParse(last);
    notifyListeners();
  }

  /// Free Pro videos left from the welcome batch (3, 2, 1, 0).
  int get starterLeft => (starterVideos - _starterUsed).clamp(0, starterVideos);

  /// When the next weekly free Pro video is ready (null = ready now).
  DateTime? get nextWeekly {
    final last = _weeklyLast;
    if (last == null) return null;
    final next = last.add(weekly);
    return now().isBefore(next) ? next : null;
  }

  /// Can the next video use Pro extras for free?
  bool get available => starterLeft > 0 || nextWeekly == null;

  /// Call after a Pro video is made by a free user. Uses a welcome video
  /// first, then the weekly one.
  Future<void> use() async {
    final prefs = await SharedPreferences.getInstance();
    if (starterLeft > 0) {
      _starterUsed++;
      await prefs.setInt(_starterKey, _starterUsed);
    } else {
      _weeklyLast = now();
      await prefs.setString(_weeklyKey, _weeklyLast!.toIso8601String());
    }
    notifyListeners();
  }

  /// Short status for the app, e.g. "2 free Pro videos left".
  String get status {
    if (starterLeft > 1) return '$starterLeft free Pro videos to try';
    if (starterLeft == 1) return '1 free Pro video left to try';
    final next = nextWeekly;
    if (next == null) return '1 free Pro video this week';
    final days = next.difference(now()).inHours / 24;
    final d = days.ceil();
    return 'Next free Pro video in $d day${d == 1 ? '' : 's'}';
  }

  /// Preview builds only: start the trial over, for testing.
  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_starterKey);
    await prefs.remove(_weeklyKey);
    _starterUsed = 0;
    _weeklyLast = null;
    notifyListeners();
  }
}
