import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, on this phone, whether the slide tutorial was already shown.
/// Bump the key (v2, v3...) to show a new tutorial to everyone once more.
class TutorialSeen {
  static const key = 'tutorial_seen_v1';

  static Future<bool> isSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? false;
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, true);
  }
}
