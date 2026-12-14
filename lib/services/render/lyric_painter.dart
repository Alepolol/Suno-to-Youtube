import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import 'main_command.dart';

/// Draws each lyric line onto a transparent strip (see [lyricBand]).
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
    void Function(int done, int total)? onLine,
  }) async {
    final out = <LyricOverlay>[];
    for (var i = 0; i < lines.length; i++) {
      onLine?.call(i + 1, lines.length);
      final line = lines[i];
      if (line.text.trim().isEmpty) continue;
      final path = '$folder/lyric_$i.png';
      final bytes = await _paint(line.text, width, height, lyricBand(height, aboveWaveform: aboveWaveform).height);
      await File(path).writeAsBytes(bytes);
      out.add(LyricOverlay(imagePath: path, start: line.start, end: line.end));
    }
    return out;
  }

  /// A fully see-through picture for the gaps between lyric lines.
  static Future<String> paintBlank({
    required int width,
    required int height,
    required String folder,
    bool aboveWaveform = false,
  }) async {
    final band = lyricBand(height, aboveWaveform: aboveWaveform).height;
    final recorder = ui.PictureRecorder();
    Canvas(recorder, Rect.fromLTWH(0, 0, width.toDouble(), band.toDouble()));
    final image = await recorder.endRecording().toImage(width, band);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final path = '$folder/lyric_blank.png';
    await File(path).writeAsBytes(data!.buffer.asUint8List());
    return path;
  }

  /// [h] is the full frame height (sets the font size); [band] is the
  /// height of the strip actually drawn.
  static Future<List<int>> _paint(String text, int w, int h, int band) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w.toDouble(), band.toDouble()));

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

    // Text sits on the bottom edge of the strip (the strip itself is placed
    // above the waveform if there is one).
    final offset = Offset((w - painter.width) / 2, band - h * lyricMargin - painter.height);
    painter.paint(canvas, offset);

    final image = await recorder.endRecording().toImage(w, band);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}
