import 'dart:ui' as ui;

import '../../models/frame_options.dart';

/// The pixel size the video will have, worked out the same way the
/// renderer does (for "Same as photo": long side 1920, other side even).
Future<(int, int)> videoFrameSize(String imagePath, VideoShape shape) async {
  if (shape.width != null) return (shape.width!, shape.height!);
  try {
    final buffer = await ui.ImmutableBuffer.fromFilePath(imagePath);
    final d = await ui.ImageDescriptor.encoded(buffer);
    final iw = d.width, ih = d.height;
    d.dispose();
    buffer.dispose();
    int even(double v) => (v / 2).round() * 2;
    return iw >= ih ? (1920, even(1920 * ih / iw)) : (even(1920 * iw / ih), 1920);
  } catch (_) {
    return (1080, 1920);
  }
}
