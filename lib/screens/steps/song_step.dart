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
    this.albumMode = false,
    this.onAlbumMode,
    this.album,
    this.albumLocked = false,
    this.albumNote,
  });

  /// Free user who already made their free album: Album shows a lock and
  /// tapping it explains why (the wizard opens that, not this screen).
  final bool albumLocked;

  /// Short note under the switch for free users, e.g. "1 free album to try".
  final String? albumNote;

  /// Album mode: several songs in one video. [album] is the album screen.
  final bool albumMode;
  final ValueChanged<bool>? onAlbumMode;
  final Widget? album;

  final PickedFile? audio;
  final TextEditingController titleController;
  final VoidCallback onPick;
  final VoidCallback onCopyTitle;

  @override
  Widget build(BuildContext context) {
    final picked = audio;
    final toggle = onAlbumMode == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: [
                    const ButtonSegment(value: false, icon: Icon(Icons.music_note_rounded), label: Text('Single')),
                    ButtonSegment(
                      value: true,
                      icon: Icon(albumLocked ? Icons.lock_rounded : Icons.album_rounded),
                      label: const Text('Album'),
                    ),
                  ],
                  selected: {albumMode},
                  onSelectionChanged: (v) => onAlbumMode!(v.first),
                ),
                if (albumNote != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    albumNote!,
                    key: const ValueKey('album-note'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Brand.muted, fontSize: 12),
                  ),
                ],
              ],
            ),
          );
    if (albumMode && album != null) {
      return Column(children: [?toggle, Expanded(child: album!)]);
    }
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ?toggle,
        PickTile(
          icon: Icons.music_note_rounded,
          title: picked?.name ?? 'Choose a song',
          subtitle: picked == null ? 'An MP3, M4A or WAV from your phone' : 'Tap to change',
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
