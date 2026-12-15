import 'package:gal/gal.dart';

/// Saves the finished video into the phone's gallery (album
/// "Suno to YouTube"), so it can be uploaded later from YouTube, Gallery,
/// a PC or anywhere else, and doesn't vanish if the share menu gets closed.
class GalleryService {
  static const album = 'Suno to YouTube';

  /// Returns null when saved, or a friendly reason when it didn't work.
  static Future<String?> saveVideo(String path) async {
    try {
      await Gal.putVideo(path, album: album);
      return null;
    } on GalException catch (e) {
      return switch (e.type) {
        GalExceptionType.permissionDenied =>
          'The app needs permission to save to your gallery. Allow it in Settings and try again.',
        GalExceptionType.notEnoughSpace => 'Your phone is out of space. Free some up and try again.',
        _ => 'Couldn\'t save the video. Please try again.',
      };
    } catch (_) {
      return 'Couldn\'t save the video. Please try again.';
    }
  }
}
