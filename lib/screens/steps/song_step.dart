import 'package:material_ui/material_ui.dart';

import '../../services/picker_service.dart';
import '../../theme/brand.dart';
import '../../widgets/pick_tile.dart';

/// Step 1: choose the song and set its title.
class SongStep extends StatelessWidget {
  const SongStep({
    super.key,
    required this.audio,
    required this.titleController,
    required this.onPick,
    required this.onCopyTitle,
  });

  final PickedFile? audio;
  final TextEditingController titleController;
  final VoidCallback onPick;
  final VoidCallback onCopyTitle;

  @override
  Widget build(BuildContext context) {
    final picked = audio;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        PickTile(
          icon: Icons.music_note_rounded,
          title: picked?.name ?? 'Choose a song',
          subtitle: picked == null ? 'The MP3 you downloaded from Suno' : 'Tap to change',
          picked: picked != null,
          onTap: onPick,
        ),
        if (picked != null) ...[
          const SizedBox(height: 24),
          const Text('Video title', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: titleController,
            decoration: InputDecoration(
              hintText: 'Song title',
              suffixIcon: IconButton(
                tooltip: 'Copy title',
                icon: const Icon(Icons.copy_rounded, color: Brand.muted),
                onPressed: onCopyTitle,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Used for the file name. Copy it to paste into YouTube later.',
            style: TextStyle(color: Brand.muted, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
