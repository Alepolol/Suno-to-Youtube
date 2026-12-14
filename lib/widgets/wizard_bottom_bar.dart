import 'package:material_ui/material_ui.dart';

import '../theme/brand.dart';
import 'gradient_button.dart';

/// Back / Next buttons under every step. Next is hidden on the last step,
/// where the Make video button and slider take over.
class WizardBottomBar extends StatelessWidget {
  const WizardBottomBar({
    super.key,
    required this.step,
    required this.lastStep,
    required this.canGoNext,
    required this.locked,
    required this.onBack,
    required this.onNext,
  });

  final int step;
  final int lastStep;
  final bool canGoNext;

  /// True while a video is being made: no moving between steps.
  final bool locked;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final showBack = step > 0;
    final showNext = step < lastStep;
    if (!showBack && !showNext) return const SizedBox.shrink();
    return Row(
      children: [
        if (showBack)
          TextButton.icon(
            onPressed: locked ? null : onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Back'),
            style: TextButton.styleFrom(foregroundColor: Brand.muted),
          ),
        if (showNext) ...[
          if (showBack) const SizedBox(width: 12),
          Expanded(
            child: GradientButton(
              label: 'Next',
              icon: Icons.arrow_forward_rounded,
              onPressed: canGoNext && !locked ? onNext : null,
            ),
          ),
        ],
      ],
    );
  }
}
