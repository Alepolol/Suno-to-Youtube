import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import 'main_command.dart';

/// Draws each lyric line onto a transparent picture the size of the video.
/// FFmpeg then lays these pictures over the video at the right moments.
///
/// Drawing text here (instead of inside FFmpeg) means the lyrics use the
/// app's own font and handle Malay and English the same way.
class LyricPainter {
  static Future<List<LyricOverlay>> paintAll(
    List<LyricLine> lines, {
    required int width,
    required int height,
    required String folder,
    bool aboveWaveform = false,
  }) async {
    final out = <LyricOverlay>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.text.trim().isEmpty) continue;
      final path = '$folder/lyric_$i.png';
      final bytes = await _paint(line.text, width, height, aboveWaveform);
      await File(path).writeAsBytes(bytes);
      out.add(LyricOverlay(imagePath: path, start: line.start, end: line.end));
    }
    return out;
  }

  static Future<List<int>> _paint(String text, int w, int h, bool aboveWaveform) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));

    // Size the text to the frame: about 6% of the short side.
    final fontSize = math.min(w, h) * 0.06;
    final painter = TextPainter(
      text: TextSpan(
        text: text.trim(),
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.2,
          shadows: const [
            Shadow(color: Color(0xCC000000), blurRadius: 12, offset: Offset(0, 3)),
          ],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: w * 0.86);

    // Sit in the lower part of the frame, above the waveform if there is one.
    final bottom = h * (aboveWaveform ? 0.74 : 0.88);
    final offset = Offset((w - painter.width) / 2, bottom - painter.height);
    painter.paint(canvas, offset);

    final image = await recorder.endRecording().toImage(w, h);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}
