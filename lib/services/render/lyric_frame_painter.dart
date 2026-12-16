import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/style/lyric_effect.dart';
import '../../models/style/lyric_motion.dart';
import '../../models/style/text_position.dart';
import '../../models/style/video_style.dart';
import 'lyric_motion_plan.dart';
import 'main_command.dart';

/// Draws ONE lyric picture (one moment of one line) in a given style.
/// Used both for the real video and for the live preview, so what you
/// see in the preview is exactly what ends up in the video.
class LyricFramePainter {
  LyricFramePainter({required this.style, required this.width, required this.frameHeight, required this.aboveWaveform});

  final VideoStyle style;
  final int width;
  final int frameHeight;
  final bool aboveWaveform;

  int get bandHeight => lyricBand(frameHeight, aboveWaveform: aboveWaveform, position: style.position, lyricY: style.lyricY).height;

  double get fontSize => math.min(width, frameHeight) * 0.06 * style.font.scale;

  /// Draws [text] at animation moment [state] onto [canvas] (strip-sized).
  void paint(Canvas canvas, String text, LyricFrameState state) {
    final t = style.font.upper ? text.trim().toUpperCase() : text.trim();
    final theme = style.theme;
    final textColor = Color(0xFF000000 | theme.text);
    final accent = Color(0xFF000000 | theme.accent);
    final darkText = textColor.computeLuminance() < 0.4;
    final fs = fontSize;

    // Each word may get its own colour (karaoke), be hidden (typewriter,
    // word by word) or be emphasised (word by word).
    final spans = <InlineSpan>[];
    final words = t.split(' ');
    final kinetic = style.motion == LyricMotion.kinetic;
    final big = kinetic ? emphasisWords(words) : const <int>{};
    var charsLeft = state.chars ?? 1 << 30;
    for (var i = 0; i < words.length; i++) {
      final word = i < words.length - 1 ? '${words[i]} ' : words[i];
      final sung = state.sungWords == null || i < state.sungWords!;
      final size = big.contains(i) ? fs * 1.3 : fs;
      final shown = state.shownWords == null || i < state.shownWords!;
      final visible = shown ? word.substring(0, math.min(word.length, math.max(0, charsLeft))) : '';
      final hidden = word.substring(visible.length);
      charsLeft -= word.length;
      var colour = state.sungWords == null ? textColor : (sung ? accent : textColor.withValues(alpha: 0.55));
      if (big.contains(i)) colour = accent;
      // The newest word fades in.
      final fresh = state.shownWords != null && i == state.shownWords! - 1 && state.freshAlpha < 1;
      if (visible.isNotEmpty) {
        final look = _look(colour, size, accent, darkText, sung);
        spans.add(TextSpan(
          text: visible,
          style: fresh ? look.copyWith(color: look.color?.withValues(alpha: state.freshAlpha)) : look,
        ));
      }
      // Hidden letters still take up room, so the line doesn't jump around.
      if (hidden.isNotEmpty) {
        spans.add(TextSpan(text: hidden, style: TextStyle(color: const Color(0x00000000), fontSize: size)));
      }
    }

    TextPainter layout(List<InlineSpan> children) => TextPainter(
          text: TextSpan(
            style: TextStyle(fontFamily: style.font.family, fontSize: fs, height: 1.2),
            children: children,
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          maxLines: 3,
          ellipsis: '…',
        )..layout(maxWidth: width * 0.86);

    final painter = layout(spans);
    final band = bandHeight.toDouble();
    final margin = frameHeight * lyricMargin;
    // Dragged lyrics sit in the middle of their band.
    final dy = switch (style.lyricY != null ? TextPosition.middle : style.position) {
      TextPosition.top => margin,
      TextPosition.middle => (band - painter.height) / 2,
      TextPosition.bottom => band - margin - painter.height,
    };
    final origin = Offset((width - painter.width) / 2, dy + state.dy * fs);
    final centre = origin + Offset(painter.width / 2, painter.height / 2);

    canvas.save();
    if (state.alpha < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, state.alpha));
    }
    if (state.scale != 1) {
      canvas
        ..translate(centre.dx, centre.dy)
        ..scale(state.scale)
        ..translate(-centre.dx, -centre.dy);
    }

    if (style.effect == LyricEffect.box) {
      final pad = fs * 0.35;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx - pad, origin.dy - pad * 0.6, painter.width + pad * 2, painter.height + pad * 1.2),
        Radius.circular(fs * 0.3),
      );
      canvas.drawRRect(rect, Paint()..color = darkText ? const Color(0xE6FFFFFF) : const Color(0x99000000));
    }

    if (style.effect == LyricEffect.outline) {
      // Thick stroke underneath, normal text on top.
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = fs * 0.14
        ..strokeJoin = StrokeJoin.round
        ..color = darkText ? Colors.white : Colors.black;
      layout([
        for (final s in spans)
          if (s is TextSpan && (s.style?.color?.a ?? 1) > 0)
            TextSpan(text: s.text, style: TextStyle(fontSize: s.style?.fontSize ?? fs, foreground: stroke))
          else
            s,
      ]).paint(canvas, origin);
    }

    painter.paint(canvas, origin);
    if (state.alpha < 1) canvas.restore();
    canvas.restore();
  }

  /// Word by word: the 1 or 2 strongest words of a line (the longest ones,
  /// 5+ letters) get drawn bigger, in the accent colour.
  static Set<int> emphasisWords(List<String> words) {
    int letters(String w) => w.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '').length;
    final ranked = [for (var i = 0; i < words.length; i++) i]
      ..sort((a, b) => letters(words[b]).compareTo(letters(words[a])));
    final pick = ranked.where((i) => letters(words[i]) >= 5).take(words.length > 6 ? 2 : 1);
    return pick.toSet();
  }

  /// The text look for one piece of a line, per effect.
  TextStyle _look(Color colour, double fs, Color accent, bool darkText, bool sung) {
    switch (style.effect) {
      case LyricEffect.shadow:
        // A tight shadow for crisp edges plus a wide soft one so thin fonts
        // still read on busy photos.
        final c = darkText ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
        return TextStyle(color: colour, fontSize: fs, shadows: [
          Shadow(color: c.withValues(alpha: 0.85), blurRadius: fs * 0.12, offset: Offset(0, fs * 0.03)),
          Shadow(color: c.withValues(alpha: 0.55), blurRadius: fs * 0.45),
        ]);
      case LyricEffect.glow:
        // Stacked glows: tight and bright, then wide and soft.
        return TextStyle(color: colour, fontSize: fs, shadows: [
          Shadow(color: accent, blurRadius: fs * 0.12),
          Shadow(color: accent, blurRadius: fs * 0.3),
          Shadow(color: accent.withValues(alpha: 0.8), blurRadius: fs * 0.6),
          Shadow(color: const Color(0x99000000), blurRadius: fs * 0.9),
        ]);
      case LyricEffect.gradient:
        if (!sung) return TextStyle(color: colour, fontSize: fs);
        return TextStyle(
          fontSize: fs,
          foreground: Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, 0),
              Offset(0, fs * 1.2),
              [Color(0xFF000000 | style.theme.text), accent],
            ),
          shadows: [
            Shadow(color: const Color(0xCC000000), blurRadius: fs * 0.12, offset: Offset(0, fs * 0.03)),
            Shadow(color: const Color(0x88000000), blurRadius: fs * 0.45),
          ],
        );
      case LyricEffect.outline:
      case LyricEffect.box:
        return TextStyle(color: colour, fontSize: fs);
    }
  }

  /// Draws one moment to a picture the size of the lyric strip.
  Future<ui.Image> toImage(String text, LyricFrameState state) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width.toDouble(), bandHeight.toDouble()));
    paint(canvas, text, state);
    return recorder.endRecording().toImage(width, bandHeight);
  }
}
