import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import '../../models/lyric_line.dart';
import '../../models/style/video_style.dart';
import '../app_foreground.dart';
import 'lyric_frame_painter.dart';
import 'lyric_motion_plan.dart';
import 'main_command.dart';

/// Turns every lyric line into the small strip pictures FFmpeg plays in a
/// row. Animated styles make several pictures per line (see planMotion).
class LyricPainter {
  static Future<List<LyricOverlay>> paintAll(
    List<LyricLine> lines, {
    required VideoStyle style,
    required int width,
    required int height,
    required String folder,
    required int fps,
    bool aboveWaveform = false,
    void Function(int done, int total)? onLine,
    void Function()? onNeedsApp,
  }) async {
    final painter = LyricFramePainter(style: style, width: width, frameHeight: height, aboveWaveform: aboveWaveform);
    final out = <LyricOverlay>[];
    for (var i = 0; i < lines.length; i++) {
      onLine?.call(i + 1, lines.length);
      final line = lines[i];
      if (line.text.trim().isEmpty) continue;
      final plan = planMotion(style.motion, line.text, line.end - line.start, fps: fps, wordOffsets: line.words);
      for (var k = 0; k < plan.length; k++) {
        final f = plan[k];
        final path = '$folder/lyric_${i}_$k.png';
        await _save(await _draw(() => painter.toImage(line.text, f.state), onNeedsApp), path);
        out.add(LyricOverlay(imagePath: path, start: line.start + f.offset, end: line.start + f.offset + f.duration));
      }
    }
    return out;
  }

  /// A fully see-through strip for the gaps between lyric lines.
  static Future<String> paintBlank({
    required VideoStyle style,
    required int width,
    required int height,
    required String folder,
    bool aboveWaveform = false,
  }) async {
    final band = lyricBand(height, aboveWaveform: aboveWaveform, position: style.position, lyricY: style.lyricY).height;
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, width.toDouble(), band.toDouble()));
    final path = '$folder/lyric_blank.png';
    await _save(await recorder.endRecording().toImage(width, band), path);
    return path;
  }

  /// Draws one picture. Some phones won't draw graphics while the app is in
  /// the background; if a picture takes too long, we ask the user (through
  /// [onNeedsApp]) to open the app, wait until they do, then try again.
  static Future<ui.Image> _draw(Future<ui.Image> Function() draw, void Function()? onNeedsApp) async {
    try {
      return await draw().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      onNeedsApp?.call();
      await AppForeground.waitUntilOnScreen();
      return draw();
    }
  }

  static Future<void> _save(ui.Image image, String path) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await File(path).writeAsBytes(data!.buffer.asUint8List());
  }
}
