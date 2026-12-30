import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';

import '../utils/youtube_text.dart' show playLink;

/// "Rate OptiRender" and "Share OptiRender" in About.
class AppLinks {
  static const shareText = 'I make music videos from my songs with OptiRender. Try it: $playLink';

  /// Opens OptiRender's page in the Play Store, where people can rate it.
  static Future<void> rate() => InAppReview.instance.openStoreListing();

  /// Android's share menu with a short line and the Play Store link.
  static Future<void> share() =>
      const MethodChannel('suno/share').invokeMethod('shareText', {'text': shareText});
}
