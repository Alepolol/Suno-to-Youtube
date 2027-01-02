import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Remembers a finished video you haven't looked at, shared or saved yet,
/// so if Android closes the app while you're away, the app can tell you
/// it's waiting in My videos when you come back.
class UnseenVideo {
  static const _key = 'unseen_video';

  static Future<void> set(String path) async =>
      (await SharedPreferences.getInstance()).setString(_key, path);

  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);

  /// The waiting video's path, or null. Forgets it if the file is gone.
  static Future<String?> get() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_key);
    if (path == null) return null;
    if (File(path).existsSync()) return path;
    await prefs.remove(_key);
    return null;
  }
}
