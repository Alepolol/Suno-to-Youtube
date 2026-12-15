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
    this.trialNote,
  });

  final bool isPro;
  final bool waveform;
  final ValueChanged<bool> onWaveform;

  /// Opens the upgrade screen.
  final VoidCallback onLocked;

  /// Slideshow and lyrics tiles, added by later stages.
  final List<Widget> extraTiles;

  /// Free users: how many free Pro videos they have (null for Pro).
  final String? trialNote;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (trialNote != null)
          GestureDetector(
            onTap: onLocked,
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Brand.sunoOrange.withValues(alpha: 0.6)),
                color: Brand.sunoOrange.withValues(alpha: 0.08),
              ),
              child: Row(
                children: [
                  const Text('🎁', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(trialNote!, style: const TextStyle(fontWeight: FontWeight.w700))),
                  const Text('Go Pro', style: TextStyle(color: Brand.sunoOrange, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ExtraTile(
          icon: Icons.graphic_eq_rounded,
          title: 'Sound wave',
          subtitle: 'Animated wave that moves with your song. Free!',
          // Free for everyone. Wave styles and colours stay Pro.
          locked: false,
          pro: false,
          onTap: () => onWaveform(!waveform),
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
