import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/style/video_style.dart';
import '../../utils/title_split.dart';

/// Draws the title card: song name big, artist under it, in the chosen
/// style's font and colours, on a see-through full-size picture. It shows
/// for the first few seconds of the video (see titleCardSeconds).
class TitleCardPainter {
  static Future<String?> paint({
    required String title,
    required VideoStyle style,
    required int width,
    required int height,
    required String folder,
  }) async {
    final parts = splitTitle(title);
    if (parts.song.isEmpty) return null;
    final base = math.min(width, height).toDouble();
    final accent = Color(0xFF000000 | style.theme.accent);
    final text = Color(0xFF000000 | style.theme.text);
    final dark = text.computeLuminance() < 0.4;
    final shadow = [
      Shadow(color: dark ? const Color(0xCCFFFFFF) : const Color(0xCC000000), blurRadius: base * 0.012),
      Shadow(color: dark ? const Color(0x88FFFFFF) : const Color(0x99000000), blurRadius: base * 0.05),
    ];
    String up(String s) => style.font.upper ? s.toUpperCase() : s;

    final painter = TextPainter(
      text: TextSpan(children: [
        TextSpan(
          text: up(parts.song),
          style: TextStyle(
            fontFamily: style.font.family,
            fontSize: base * 0.095 * style.font.scale,
            color: text,
            height: 1.1,
            shadows: shadow,
          ),
        ),
        if (parts.artist != null)
          TextSpan(
            text: '\n${up(parts.artist!)}',
            style: TextStyle(
              fontFamily: style.font.family,
              fontSize: base * 0.05 * style.font.scale,
              color: accent,
              height: 1.6,
              letterSpacing: base * 0.004,
              shadows: shadow,
            ),
          ),
      ]),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 4,
    )..layout(maxWidth: width * 0.84);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
    // In the top third: clear of faces (usually mid-frame), the wave and
    // the lyrics.
    painter.paint(canvas, Offset((width - painter.width) / 2, height * 0.3 - painter.height / 2));
    final image = await recorder.endRecording().toImage(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final path = '$folder/title_card.png';
    await File(path).writeAsBytes(data!.buffer.asUint8List());
    return path;
  }
}
