import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/brand.dart';

/// "Slide to publish": drag the round handle all the way to the right
/// to trigger [onSlide]. Letting go early springs it back, so you can't
/// publish by accident.
class SlideToPublish extends StatefulWidget {
  const SlideToPublish({super.key, required this.onSlide, this.label = 'Slide to publish'});

  final Future<void> Function() onSlide;
  final String label;

  @override
  State<SlideToPublish> createState() => _SlideToPublishState();
}

class _SlideToPublishState extends State<SlideToPublish>
    with SingleTickerProviderStateMixin {
  static const _height = 64.0;
  static const _pad = 6.0;
  static const _knob = _height - _pad * 2;

  /// 0.0 = handle on the left, 1.0 = handle fully right.
  double _pos = 0;
  bool _busy = false;

  late final AnimationController _spring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..addListener(() => setState(() => _pos = _springFrom * (1 - _spring.value)));
  double _springFrom = 0;

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _springBack() {
    _springFrom = _pos;
    _spring.forward(from: 0);
  }

  Future<void> _release() async {
    if (_pos < 0.85) {
      _springBack();
      return;
    }
    setState(() {
      _pos = 1;
      _busy = true;
    });
    HapticFeedback.mediumImpact();
    await widget.onSlide();
    if (!mounted) return;
    setState(() => _busy = false);
    _springBack();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final travel = box.maxWidth - _knob - _pad * 2;
        final knobLeft = _pad + travel * _pos;
        return Container(
          height: _height,
          decoration: BoxDecoration(
            color: Brand.card,
            borderRadius: BorderRadius.circular(_height / 2),
            border: Border.all(color: Brand.cardBorder),
          ),
          child: Stack(
            children: [
              // Gradient trail that grows behind the handle.
              Positioned(
                left: _pad,
                top: _pad,
                bottom: _pad,
                width: knobLeft - _pad + _knob,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: Brand.gradient,
                    borderRadius: BorderRadius.circular(_knob / 2),
                  ),
                ),
              ),
              // Label fades out as you slide.
              Center(
                child: Opacity(
                  opacity: (1 - _pos * 1.6).clamp(0.0, 1.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.label,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.keyboard_double_arrow_right_rounded, color: Brand.muted),
                    ],
                  ),
                ),
              ),
              // The handle you drag.
              Positioned(
                left: knobLeft,
                top: _pad,
                child: GestureDetector(
                  onHorizontalDragUpdate: _busy
                      ? null
                      : (d) => setState(() {
                            _pos = (_pos + d.delta.dx / travel).clamp(0.0, 1.0);
                          }),
                  onHorizontalDragEnd: _busy ? null : (_) => _release(),
                  child: Container(
                    width: _knob,
                    height: _knob,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 8)],
                    ),
                    child: _busy
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Brand.youtubeRed),
                          )
                        : const Icon(Icons.play_arrow_rounded, color: Brand.youtubeRed, size: 32),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
