import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_foreground.dart';

/// Shows Google's own "Rate this app" pop-up once, after someone's
/// [askAfter]th successful video (free or Pro), while they're in the app.
///
/// Google decides whether the pop-up actually appears (it limits how often
/// any app can show it), and the app never learns if they rated or what
/// they gave. If they're in another app when the video finishes, it waits
/// for a later video.
class ReviewPrompt {
  ReviewPrompt._();
  static final instance = ReviewPrompt._();

  static const askAfter = 2;
  static const _countKey = 'review_videos_made';
  static const _askedKey = 'review_asked_v1';

  /// Swappable for tests: is the app on screen, and the actual ask.
  bool Function() onScreen = () => AppForeground.isOnScreen;
  Future<void> Function() ask = _askGoogle;
  Duration pause = const Duration(milliseconds: 1500);

  static Future<void> _askGoogle() async {
    final review = InAppReview.instance;
    if (await review.isAvailable()) await review.requestReview();
  }

  /// Call after every successful video. True if it asked this time.
  Future<bool> afterVideo() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_askedKey) ?? false) return false;
    final made = (prefs.getInt(_countKey) ?? 0) + 1;
    await prefs.setInt(_countKey, made);
    if (made < askAfter || !onScreen()) return false;
    await prefs.setBool(_askedKey, true); // once only, even if Google skips it
    // A moment to see "Your video is ready" first.
    await Future<void>.delayed(pause);
    try {
      await ask();
    } catch (_) {
      // A review pop-up problem must never get in the way of the video.
    }
    return true;
  }
}
