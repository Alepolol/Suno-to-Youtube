import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../utils/render_lines.dart';

/// The progress label under the bar. During the main stage ([rotate] on)
/// it swaps between [renderLines] every few seconds with a soft fade.
/// Short steps ("Drawing lyrics 3 of 40") show as they are.
class RotatingStage extends StatefulWidget {
  const RotatingStage({
    super.key,
    required this.stage,
    required this.percent,
    required this.rotate,
  });
  final String stage;
  final int percent;
  final bool rotate;

  @override
  State<RotatingStage> createState() => _RotatingStageState();
}

class _RotatingStageState extends State<RotatingStage> {
  Timer? _timer;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: renderLineSeconds), (_) {
      if (widget.rotate) setState(() => _i = (_i + 1) % renderLines.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.rotate ? renderLines[_i] : widget.stage;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Text(
        '$words... ${widget.percent}%',
        // Key on the words only, so the % ticking doesn't re-run the fade.
        key: ValueKey(words),
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}
