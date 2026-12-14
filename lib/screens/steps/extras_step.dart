import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';
import '../../widgets/extra_tile.dart';

/// Step 3: optional Pro extras. Free users see them locked;
/// tapping a locked one opens the upgrade screen.
class ExtrasStep extends StatelessWidget {
  const ExtrasStep({
    super.key,
    required this.isPro,
    required this.waveform,
    required this.onWaveform,
    required this.onLocked,
    this.extraTiles = const [],
  });

  final bool isPro;
  final bool waveform;
  final ValueChanged<bool> onWaveform;

  /// Opens the upgrade screen.
  final VoidCallback onLocked;

  /// Slideshow and lyrics tiles, added by later stages.
  final List<Widget> extraTiles;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ExtraTile(
          icon: Icons.graphic_eq_rounded,
          title: 'Sound wave',
          subtitle: 'Animated wave that moves with your song',
          locked: !isPro,
          onTap: isPro ? () => onWaveform(!waveform) : onLocked,
          trailing: Switch(value: waveform, onChanged: onWaveform),
        ),
        ...extraTiles,
        const SizedBox(height: 8),
        Text(
          isPro ? 'All optional. Skip with Next.' : 'Optional. Tap Next to skip.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Brand.muted, fontSize: 12),
        ),
      ],
    );
  }
}
