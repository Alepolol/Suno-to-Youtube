import 'package:material_ui/material_ui.dart';

import '../../services/my_videos.dart';
import '../../theme/brand.dart';
import '../../utils/video_info.dart';

/// One video in My videos: its name, when it was made, its size, and
/// Watch / Share / Save / Delete.
class SavedVideoCard extends StatelessWidget {
  const SavedVideoCard({
    super.key,
    required this.video,
    required this.onWatch,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
  });

  final SavedVideo video;
  final VoidCallback onWatch;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Brand.card,
        border: Border.all(color: Brand.cardBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(video.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 2),
            Text(videoInfoLine(video.made, video.bytes), style: const TextStyle(color: Brand.muted, fontSize: 12)),
            const SizedBox(height: 4),
            Row(
              children: [
                _Action(icon: Icons.play_arrow_rounded, label: 'Watch', onPressed: onWatch),
                _Action(icon: Icons.share_rounded, label: 'Share', onPressed: onShare),
                _Action(icon: Icons.download_rounded, label: 'Save', onPressed: onSave),
                const Spacer(),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded, color: Brand.muted),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 20, color: Brand.sunoOrange),
    label: Text(label, style: const TextStyle(color: Colors.white)),
    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
  );
}
