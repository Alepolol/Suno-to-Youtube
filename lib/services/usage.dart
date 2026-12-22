import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';

import '../config/analytics_keys.dart';
import '../models/render_job.dart';

/// Counts how the app is used, so we can see where people drop off:
/// which steps they reach, renders started, finished, failed or
/// cancelled, the free daily limit being hit, the Pro screen and buying.
///
/// What it sends: event names with a few plain numbers and yes/no flags.
/// Never song names, lyrics, files or anything personal.
///
/// Speed: every call is fire-and-forget. Firebase saves events and sends
/// them in batches in the background, and nothing here is awaited on the
/// render path, so rendering is untouched. If the keys aren't filled in
/// (config/analytics_keys.dart) or Firebase fails to start, every call
/// quietly does nothing.
class Usage {
  static FirebaseAnalytics? _fa;

  /// Call once after the app starts. Not awaited by anyone.
  static Future<void> init({required bool pro}) async {
    if (!AnalyticsKeys.ready) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: AnalyticsKeys.apiKey,
          appId: AnalyticsKeys.appId,
          messagingSenderId: AnalyticsKeys.senderId,
          projectId: AnalyticsKeys.projectId,
        ),
      );
      _fa = FirebaseAnalytics.instance;
      setPro(pro);
    } catch (_) {
      _fa = null; // counting is never worth breaking the app for
    }
  }

  static void _log(String name, [Map<String, Object>? params]) {
    final fa = _fa;
    if (fa == null) return;
    fa.logEvent(name: name, parameters: params).catchError((_) {});
  }

  /// Lets every report be split into Pro and free users.
  static void setPro(bool pro) =>
      _fa?.setUserProperty(name: 'pro', value: pro ? 'yes' : 'no').catchError((_) {});

  /// The user reached a wizard step (1 = song ... 4 = publish).
  static void step(int number) => _log('step_reached', {'step': number});

  static Map<String, Object> _job(RenderJob j) => {
    'album': j.isAlbum ? 1 : 0,
    'vertical': j.isShorts ? 1 : 0,
    'lyrics': j.hasLyrics ? 1 : 0,
    'video_bg': j.hasVideo ? 1 : 0,
    'slideshow': j.isSlideshow ? 1 : 0,
    'pro_extras': j.usesPro ? 1 : 0,
    if (j.isAlbum) 'album_minutes': (j.albumSeconds / 60).round(),
  };

  static void renderStarted(RenderJob j) => _log('render_started', _job(j));

  /// [took] is how long the render ran, to see real phone speeds.
  static void renderFinished(RenderJob j, Duration took) =>
      _log('render_finished', {..._job(j), 'render_seconds': took.inSeconds});

  static void renderFailed(RenderJob j) => _log('render_failed', _job(j));

  static void renderCancelled(RenderJob j, double progress) =>
      _log('render_cancelled', {..._job(j), 'percent': (progress * 100).round()});

  static void dailyLimitHit() => _log('daily_limit_hit');

  static void shared({required bool vertical}) => _log('video_shared', {'vertical': vertical ? 1 : 0});

  static void paywallOpened() => _log('paywall_opened');

  static void purchaseStarted(String plan) => _log('purchase_started', {'plan': plan});

  static void purchaseDone() => _log('purchase_done');

  static void purchaseCancelled() => _log('purchase_cancelled');

  static void purchaseFailed() => _log('purchase_failed');
}
