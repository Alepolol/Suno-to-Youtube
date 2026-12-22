import 'dart:io';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../models/frame_options.dart';
import '../../models/style/lyric_motion.dart';
import '../../models/style/text_position.dart';
import '../../models/style/video_style.dart';
import '../../services/render/lyric_frame_painter.dart';
import '../../services/render/lyric_motion_plan.dart';
import 'lyric_preview_painter.dart';
import 'wave_preview_painter.dart';

/// A live mock-up of the finished video: cover in its frame, shading,
/// sound wave and one lyric line in the chosen style. An empty [lyric]
/// shows no lyrics (and no lyric shading), just the cover and the wave.
///
/// With [animate] on, the lyric line plays its motion on a loop and the
/// wave wobbles. Off (for the small preset cards) it shows one still moment.
class StylePreview extends StatefulWidget {
  const StylePreview({
    super.key,
    required this.imagePath,
    required this.frameSize,
    required this.fit,
    required this.style,
    required this.waveform,
    required this.lyric,
    this.animate = true,
    this.cacheWidth = 900,
    this.onLyricDrag,
    this.onLyricDragEnd,
  });

  /// Dragging up/down on the preview moves the lyrics. Gives the new
  /// spot as a fraction of the height (0 top, 1 bottom). Null = no dragging.
  final ValueChanged<double>? onLyricDrag;
  final VoidCallback? onLyricDragEnd;

  final String imagePath;
  final (int, int) frameSize;
  final FitStyle fit;
  final VideoStyle style;
  final bool waveform;
  final String lyric;
  final bool animate;

  /// Pictures are decoded at this width to save memory.
  final int cacheWidth;

  @override
  State<StylePreview> createState() => _StylePreviewState();
}

class _StylePreviewState extends State<StylePreview> with SingleTickerProviderStateMixin {
  // One loop: the line shows for 2.8s, then a short gap.
  static const _lineSeconds = 2.8, _loopSeconds = 3.4;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _clock.repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// Which animation moment to show at time [t] seconds into the loop.
  LyricFrameState _stateAt(double t) {
    final s = widget.style;
    final words = widget.lyric.trim().split(RegExp(r'\s+')).length;
    if (!widget.animate) {
      return s.motion == LyricMotion.karaoke ? LyricFrameState(sungWords: (words / 2).ceil()) : LyricFrameState.full;
    }
    if (t > _lineSeconds) return s.motion == LyricMotion.none ? LyricFrameState.full : const LyricFrameState(alpha: 0);
    final plan = planMotion(s.motion, widget.lyric, _lineSeconds);
    return plan.lastWhere((f) => f.offset <= t, orElse: () => plan.first).state;
  }

  /// Which part of the frame the lyrics sit in (dragged ones included).
  static TextPosition _zone(VideoStyle s) {
    final y = s.lyricY;
    if (y == null) return s.position;
    return y < 0.35 ? TextPosition.top : (y > 0.62 ? TextPosition.bottom : TextPosition.middle);
  }

  @override
  Widget build(BuildContext context) {
    final (w, h) = widget.frameSize;
    final s = widget.style;
    final file = File(widget.imagePath);
    final hasLyric = widget.lyric.trim().isNotEmpty;
    final painter = LyricFramePainter(style: s, width: w, frameHeight: h, aboveWaveform: widget.waveform);
    Widget img(BoxFit fit) => Image.file(file, fit: fit, cacheWidth: widget.cacheWidth, gaplessPlayback: true);

    final preview = AspectRatio(
      aspectRatio: w / h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.animate ? 10 : 6),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Cover, the same three ways the renderer frames it.
            if (widget.fit == FitStyle.blur && widget.animate)
              ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: img(BoxFit.cover))
            else
              const ColoredBox(color: Colors.black),
            img(widget.fit == FitStyle.crop || !widget.animate ? BoxFit.cover : BoxFit.contain),
            // Shading behind the wave and lyrics (matches the renderer's).
            if (widget.waveform || (hasLyric && _zone(s) == TextPosition.bottom)) _shade(Alignment.bottomCenter),
            if (hasLyric && _zone(s) == TextPosition.top) _shade(Alignment.topCenter),
            if (hasLyric && _zone(s) == TextPosition.middle) const ColoredBox(color: Color(0x33000000)),
            AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final t = _clock.value * _loopSeconds;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (widget.waveform)
                      FractionallySizedBox(
                        alignment: Alignment(0, 1 - 2 * 0.05 / 0.82),
                        heightFactor: 0.18,
                        widthFactor: 1,
                        child: CustomPaint(
                          painter: WavePreviewPainter(
                            style: s.wave,
                            start: Color(0xFF000000 | s.theme.waveStart),
                            end: Color(0xFF000000 | s.theme.waveEnd),
                            phase: t,
                          ),
                        ),
                      ),
                    if (hasLyric)
                      CustomPaint(
                        painter: LyricPreviewPainter(painter: painter, text: widget.lyric, state: _stateAt(t)),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
    final drag = widget.onLyricDrag;
    if (drag == null) return preview;
    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (d) {
          final ctx = context.findRenderObject() as RenderBox?;
          final height = ctx?.size.height ?? box.maxHeight;
          if (height > 0) drag((d.localPosition.dy / height).clamp(0.08, 0.92));
        },
        onVerticalDragEnd: (_) => widget.onLyricDragEnd?.call(),
        child: preview,
      ),
    );
  }

  Widget _shade(Alignment from) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: from,
        end: -from,
        colors: const [Color(0xA6000000), Color(0x00000000)],
        stops: const [0, 0.45],
      ),
    ),
  );
}
