import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import 'app_foreground.dart';
import 'ready_notification.dart';

/// Lets the video keep rendering while you use other apps.
///
/// Android freezes or kills apps that work in the background unless they
/// run a "foreground service": an ongoing notification that tells you
/// something is happening. That's what this is. It shows the progress,
/// and when the video is done it changes to "ready, tap to publish".
///
/// Swiping the app closed from recent apps still stops the render (that's
/// android:stopWithTask in the manifest). Don't use the plugin's own
/// stopWithTask option: it stops the service as soon as you LEAVE the app,
/// which is the opposite of what we want.
class BackgroundRender {
  static const _id = 801;
  static int _lastPercent = -1;
  static String _lastStage = '';

  /// Call once at app start.
  static void init() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'video_render',
        channelName: 'Making videos',
        channelDescription: 'Shows progress while your video is being made',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true, // keep the CPU awake while the screen is off
      ),
    );
  }

  /// Starts the notification. Asks for notification permission the first
  /// time (Android 13+). If refused, rendering still works; you just won't
  /// see the progress notification.
  static String _title = 'Making your video';

  /// [title] e.g. "Making your video" or "Syncing your lyrics".
  static Future<void> start({String title = 'Making your video'}) async {
    _title = title;
    _lastPercent = -1;
    _lastStage = '';
    ReadyNotification.cancel().ignore(); // clear an old "ready" alert
    try {
      if (await FlutterForegroundTask.checkNotificationPermission() != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }
      if (await FlutterForegroundTask.isRunningService) await FlutterForegroundTask.stopService();
      await FlutterForegroundTask.startService(
        serviceId: _id,
        serviceTypes: const [ForegroundServiceTypes.mediaProcessing, ForegroundServiceTypes.dataSync],
        notificationTitle: title,
        notificationText: 'Starting...',
        notificationIcon: const NotificationIcon(metaDataName: 'com.optimist.sunotoyoutube.render_icon'),
      );
    } catch (_) {
      // Never let the notification stop the video from being made.
    }
  }

  /// Updates the notification, at most once per whole percent.
  static void progress(double fraction, String stage) {
    final pct = (fraction * 100).floor();
    if (pct == _lastPercent && stage == _lastStage) return;
    _lastPercent = pct;
    _lastStage = stage;
    FlutterForegroundTask.updateService(notificationTitle: '$_title · $pct%', notificationText: stage)
        .ignore();
  }

  /// Ends the progress notification. If the user is in another app, a
  /// separate pop-up says the video is ready (or failed); tapping it opens
  /// the app. The pop-up clears itself once the app is opened.
  static Future<void> finish({
    required bool ok,
    bool cancelled = false,
    String okTitle = 'Your video is ready 🎉',
    String okText = 'Tap to publish it to YouTube',
    String failTitle = 'Your video could not be made',
    String failText = 'Tap to open the app and try again',
  }) async {
    await _stop();
    if (cancelled || AppForeground.isOnScreen) return;
    await ReadyNotification.show(ok ? okTitle : failTitle, ok ? okText : failText);
    await AppForeground.waitUntilOnScreen();
    await ReadyNotification.cancel();
  }

  /// Shows a message in the notification (e.g. "open the app to continue").
  static void say(String title, String text) =>
      FlutterForegroundTask.updateService(notificationTitle: title, notificationText: text).ignore();

  static Future<void> _stop() async {
    try {
      if (await FlutterForegroundTask.isRunningService) await FlutterForegroundTask.stopService();
    } catch (_) {}
  }
}
