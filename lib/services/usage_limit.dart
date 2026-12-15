import 'package:shared_preferences/shared_preferences.dart';

/// Counts how many videos were made today and enforces the free daily limit.
///
/// The count lives only on the phone (no server). It resets automatically
/// on a new day. Note: someone could get around it by clearing the app's
/// data, which is fine for a free tier.
class UsageLimit {
  /// Free videos per day. Pro users have no limit.
  static const freePerDay = 3;

  static const _dayKey = 'usage_day';
  static const _countKey = 'usage_count';

  /// Today's date as text, e.g. "2026-12-14", in the phone's local time.
  static String _today() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}-${two(n.month)}-${two(n.day)}';
  }

  /// How many videos were made today.
  static Future<int> usedToday() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_dayKey) != _today()) return 0; // a new day
    return prefs.getInt(_countKey) ?? 0;
  }

  /// How many free videos are left today (never below 0).
  static Future<int> remainingToday() async {
    final left = freePerDay - await usedToday();
    return left < 0 ? 0 : left;
  }

  /// Call once after a video is successfully made.
  static Future<void> recordVideo() async {
    final prefs = await SharedPreferences.getInstance();
    final used = await usedToday();
    await prefs.setString(_dayKey, _today());
    await prefs.setInt(_countKey, used + 1);
  }

  /// Preview builds only: clear today's count, for testing.
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dayKey);
    await prefs.remove(_countKey);
  }
}
