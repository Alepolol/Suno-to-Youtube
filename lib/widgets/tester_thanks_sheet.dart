import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/edition.dart';
import '../models/style/presets.dart';
import '../theme/brand.dart';
import 'gradient_button.dart';

/// The one-time surprise testers see when they open the updated app:
/// a thank you, and the news that Pro is free for them.
class TesterThanksSheet extends StatelessWidget {
  const TesterThanksSheet({super.key});

  static const _seenKey = 'tester_thanks_seen_v1';

  static final _gifts = [
    (Icons.lyrics_rounded, 'Lyric videos, synced by AI'),
    (Icons.palette_rounded, '${StylePreset.all.length} styles, or mix your own'),
    (Icons.graphic_eq_rounded, 'Sound waves that move with your song'),
    (Icons.collections_rounded, 'Photo slideshows'),
    (Icons.all_inclusive_rounded, 'No daily limit'),
  ];

  /// Shows the surprise once (tester edition only).
  static Future<void> maybeShow(BuildContext context) async {
    if (!kTesterEdition) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_seenKey) ?? false) return;
    if (!context.mounted) return;
    await prefs.setBool(_seenKey, true);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const TesterThanksSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Brand.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        gradient: Brand.backgroundGlow,
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      child: SafeArea(
        top: false,
        // Scrolls on short screens so the button is never cut off.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎁', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 8),
              const GradientText('Surprise!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              const Text(
                'Thank you for testing OptiRender 🙏\n'
                'You\'re one of the people getting this app onto Google Play.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Brand.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Brand.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('As a thank you, Pro is yours. Free, for life.',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 12),
                    for (final g in _gifts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Icon(g.$1, color: Brand.sunoOrange, size: 20),
                            const SizedBox(width: 12),
                            Expanded(child: Text(g.$2)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Please keep the app installed. Google needs testers for 14 days before it can go live for everyone.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Brand.muted, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: GradientButton(label: 'Let\'s make something', onPressed: () => Navigator.pop(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
