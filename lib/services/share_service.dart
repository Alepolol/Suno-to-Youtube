import 'package:flutter/services.dart';

/// Hands the finished video to Android's share menu.
/// The user taps YouTube there, and the official YouTube app opens
/// with the video ready for title and description. Because the
/// official app does the upload, videos are NOT locked to private.
///
/// Shares the saved file directly (see VideoShare.kt), so sharing one
/// video never disturbs another that YouTube is still uploading.
class ShareService {
  static const _channel = MethodChannel('suno/share');

  static Future<void> shareVideo(String videoPath, String title) =>
      _channel.invokeMethod('shareVideo', {'path': videoPath, 'title': title});
}
