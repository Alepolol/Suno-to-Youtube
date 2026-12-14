import 'package:flutter/services.dart';

/// The loud "Your video is ready" pop-up (Android code in MainActivity.kt).
/// Failures are ignored: a missing notification must never break a render.
class ReadyNotification {
  static const _channel = MethodChannel('suno/ready_notification');

  static Future<void> show(String title, String body) async {
    try {
      await _channel.invokeMethod('show', {'title': title, 'body': body});
    } catch (_) {}
  }

  static Future<void> cancel() async {
    try {
      await _channel.invokeMethod('cancel');
    } catch (_) {}
  }
}
