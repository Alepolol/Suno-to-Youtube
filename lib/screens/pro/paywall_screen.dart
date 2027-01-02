import 'package:material_ui/material_ui.dart';

import '../../models/style/presets.dart';
import '../../services/pro_status.dart';
import '../../services/pro_trial.dart';
import '../../services/step_counter.dart';
import '../../services/free_album.dart';
import '../../services/usage_limit.dart';
import '../../theme/brand.dart';
import 'founder_section.dart';
import '../../widgets/gradient_button.dart';
import 'plan_picker.dart';

/// The upgrade screen: what Pro gives you, the plans, and Subscribe.
/// Preview builds also get a test unlock button.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  static Future<void> open(BuildContext context) {
    if (!ProStatus.instance.isPro) StepCounter.instance.countOnce(CountedStep.paywall);
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PaywallScreen()));
  }

  static final _features = [
    (Icons.lyrics_rounded, 'Lyric videos', 'Your lyrics on screen, timed to the song'),
    (Icons.collections_rounded, 'Photo slideshow', 'Up to 10 photos with smooth fades'),
    (Icons.video_library_rounded, 'Video backgrounds', 'Your clips play behind the song, like a music video'),
    (Icons.album_rounded, 'Album mode', 'A whole album as one video, with YouTube timestamps'),
    (Icons.palette_rounded, '${StylePreset.all.length} styles + mix your own', 'Fonts, colours, wave styles and lyric animations'),
    (Icons.all_inclusive_rounded, 'Unlimited videos', 'No daily limit (free is ${UsageLimit.freePerDay}/day)'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      extendBodyBehindAppBar: true,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Brand.backgroundGlow),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              const GradientText('OptiRender Pro', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text(
                'Turn your songs into proper music videos.',
                style: TextStyle(color: Brand.muted, fontSize: 15),
              ),
              const SizedBox(height: 24),
              const FounderSection(),
              for (final f in _features) _FeatureRow(icon: f.$1, title: f.$2, subtitle: f.$3),
              const SizedBox(height: 24),
              const PlanPicker(),
              if (kPreviewBuild) const _PreviewUnlock(),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Brand.gradient),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(subtitle, style: const TextStyle(color: Brand.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Preview builds only: lets you test Pro features without paying.
class _PreviewUnlock extends StatelessWidget {
  const _PreviewUnlock();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProStatus.instance,
      builder: (context, _) {
        final on = ProStatus.instance.previewOn;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            const Text(
              'PREVIEW BUILD: test unlock (not in the real app)',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            GradientButton(
              label: on ? 'Turn Pro off' : 'Unlock Pro for testing',
              icon: on ? Icons.lock_rounded : Icons.lock_open_rounded,
              onPressed: () => ProStatus.instance.setPreviewPro(!on),
            ),
            TextButton(
              onPressed: () async {
                await ProTrial.instance.reset();
                await UsageLimit.reset();
                await FreeAlbum.instance.reset();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Free tier reset: 3 free Pro videos, 3 videos today, 1 free album.')),
                  );
                }
              },
              child: const Text('Reset free tier (start over as a new user)'),
            ),
          ],
        );
      },
    );
  }
}
