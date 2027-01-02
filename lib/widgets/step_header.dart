import 'package:material_ui/material_ui.dart';

import '../screens/about/about_screen.dart';
import '../screens/videos/my_videos_screen.dart';
import '../theme/brand.dart';

/// Top of every step: three progress bars, "Step 2 of 3" and the step title.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.step,
    required this.total,
    required this.title,
    required this.subtitle,
  });

  /// 0-based index of the current step.
  final int step;
  final int total;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < total; i++) ...[
              Expanded(child: _Bar(filled: i <= step)),
              if (i < total - 1) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                'STEP ${step + 1} OF $total',
                style: const TextStyle(
                  color: Brand.muted,
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'My videos',
              icon: const Icon(Icons.video_library_outlined, color: Brand.muted, size: 22),
              onPressed: () => MyVideosScreen.open(context),
            ),
            IconButton(
              tooltip: 'About and privacy',
              icon: const Icon(Icons.info_outline_rounded, color: Brand.muted, size: 22),
              onPressed: () => AboutScreen.open(context),
            ),
          ],
        ),
        GradientText(
          title,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: Brand.muted, fontSize: 15)),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.filled});
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: filled ? Brand.gradient : null,
        color: filled ? null : Brand.cardBorder,
      ),
    );
  }
}
