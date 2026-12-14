import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/style/wave_style.dart';

/// A pretend sound wave for the preview, drawn in the chosen wave style and
/// colours. It wobbles with [phase] so the preview feels alive. (The real
/// video uses the real song; this is only to show the look.)
class WavePreviewPainter extends CustomPainter {
  WavePreviewPainter({required this.style, required this.start, required this.end, required this.phase});

  final WaveStyle style;
  final Color start;
  final Color end;
  final double phase;

  /// Loudness 0..1 at horizontal position [x] (0..1).
  double _amp(double x) {
    final a = math.sin(x * 37 + phase * 6.0) * math.sin(x * 7.3 - phase * 2.1);
    final b = math.sin(x * 91 + phase * 11) * 0.35;
    return (0.25 + 0.75 * (a.abs() * 0.8 + b.abs() * 0.4)).clamp(0.05, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, mid = h / 2;
    final paint = Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(w, 0), [start, end])
      ..strokeCap = StrokeCap.round;

    void bars(int n, {bool fromBottom = false, bool led = false}) {
      final slot = w / n;
      for (var i = 0; i < n; i++) {
        final a = _amp(i / n);
        final bw = slot * 0.72;
        final x = i * slot;
        final bh = fromBottom ? a * h : a * h;
        final top = fromBottom ? h - bh : mid - bh / 2;
        if (led) {
          final cell = h / 22;
          for (var y = top; y < top + bh - cell * 0.3; y += cell) {
            canvas.drawRect(Rect.fromLTWH(x, y, bw, cell * 0.68), paint);
          }
        } else {
          canvas.drawRect(Rect.fromLTWH(x, top, bw, bh), paint);
        }
      }
    }

    switch (style) {
      case WaveStyle.classic:
        final path = Path()..moveTo(0, mid);
        const n = 220;
        for (var i = 0; i <= n; i++) {
          path.lineTo(w * i / n, mid - _amp(i / n) * mid * (i.isEven ? 1 : 0.7));
        }
        for (var i = n; i >= 0; i--) {
          path.lineTo(w * i / n, mid + _amp(i / n) * mid * (i.isEven ? 1 : 0.7));
        }
        canvas.drawPath(path..close(), paint);
      case WaveStyle.line:
        final path = Path();
        const n = 120;
        for (var i = 0; i <= n; i++) {
          final y = mid + math.sin(i * 0.45 + phase * 5) * _amp(i / n) * mid * 0.9;
          i == 0 ? path.moveTo(0, y) : path.lineTo(w * i / n, y);
        }
        canvas.drawPath(
          path,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2, h * 0.04),
        );
      case WaveStyle.peaks:
        const n = 90;
        paint.strokeWidth = w / n * 0.6;
        for (var i = 0; i < n; i++) {
          final a = _amp(i / n);
          final up = i % 3 == 0 ? a : a * 0.35;
          canvas.drawLine(Offset(w * i / n, mid + a * mid * 0.3), Offset(w * i / n, mid - up * mid), paint);
        }
      case WaveStyle.bars:
        bars(48);
      case WaveStyle.led:
        bars(48, led: true);
      case WaveStyle.skyline:
        bars(48, fromBottom: true);
    }
  }

  @override
  bool shouldRepaint(WavePreviewPainter old) =>
      old.phase != phase || old.style != style || old.start != start || old.end != end;
}
