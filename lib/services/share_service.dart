import 'package:share_plus/share_plus.dart';

/// Hands the finished video to Android's share menu.
/// The user taps YouTube there, and the official YouTube app opens
/// with the video ready for title and description. Because the
/// official app does the upload, videos are NOT locked to private.
class ShareService {
  static Future<void> shareVideo(String videoPath, String title) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(videoPath, mimeType: 'video/mp4')],
        title: title,
      ),
    );
  }
}
