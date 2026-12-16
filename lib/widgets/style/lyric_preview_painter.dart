import 'package:material_ui/material_ui.dart';

import '../../services/render/lyric_frame_painter.dart';
import '../../services/render/lyric_motion_plan.dart';
import '../../services/render/main_command.dart';

/// Draws a lyric line in the preview using the SAME painter as the real
/// video, just scaled down to the preview size.
class LyricPreviewPainter extends CustomPainter {
  LyricPreviewPainter({required this.painter, required this.text, required this.state});

  final LyricFramePainter painter;
  final String text;
  final LyricFrameState state;

  @override
  void paint(Canvas canvas, Size size) {
    final band = lyricBand(painter.frameHeight,
        aboveWaveform: painter.aboveWaveform, position: painter.style.position, lyricY: painter.style.lyricY);
    final scale = size.width / painter.width;
    canvas
      ..save()
      ..scale(scale)
      ..translate(0, band.top.toDouble())
      ..clipRect(Rect.fromLTWH(0, 0, painter.width.toDouble(), band.height.toDouble()));
    painter.paint(canvas, text, state);
    canvas.restore();
  }

  @override
  bool shouldRepaint(LyricPreviewPainter old) =>
      old.text != text ||
      old.painter.style != painter.style ||
      old.state != state ||
      old.painter.width != painter.width ||
      old.painter.frameHeight != painter.frameHeight ||
      old.painter.aboveWaveform != painter.aboveWaveform;
}
