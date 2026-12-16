import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

/// The vertical clip: the chorus, same look, for Shorts, TikTok and Reels.
/// Before it's made: one button. After: watch, save and share.
class ShortsCard extends StatelessWidget {
  const ShortsCard({
    super.key,
    required this.ready,
    required this.onMake,
    required this.onWatch,
    required this.onSave,
    required this.onShare,
  });

  final bool ready;
  final VoidCallback onMake, onWatch, onSave, onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Brand.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.smartphone_rounded, color: Brand.youtubeRed),
              SizedBox(width: 8),
              Text('Vertical clip', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            ready
                ? 'Your vertical clip is ready. Post it to YouTube Shorts, TikTok or Reels.'
                : 'Your chorus as a vertical clip, about 45 seconds, same look. For YouTube Shorts, TikTok and Reels, where new people find you.',
            style: const TextStyle(color: Brand.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (!ready)
            _Button(icon: Icons.bolt_rounded, label: 'Make vertical clip', onPressed: onMake, filled: true)
          else
            Row(
              children: [
                Expanded(child: _Button(icon: Icons.play_arrow_rounded, label: 'Watch', onPressed: onWatch)),
                const SizedBox(width: 8),
                Expanded(child: _Button(icon: Icons.download_rounded, label: 'Save', onPressed: onSave)),
                const SizedBox(width: 8),
                Expanded(child: _Button(icon: Icons.upload_rounded, label: 'Share', onPressed: onShare, filled: true)),
              ],
            ),
        ],
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.icon, required this.label, required this.onPressed, this.filled = false});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(30));
    final child = FittedBox(fit: BoxFit.scaleDown, child: Text(label));
    if (filled) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: child,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          backgroundColor: Brand.youtubeRed,
          foregroundColor: Colors.white,
          shape: shape,
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: child,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(46),
        foregroundColor: Colors.white,
        side: const BorderSide(color: Brand.cardBorder),
        shape: shape,
      ),
    );
  }
}
