import 'package:material_ui/material_ui.dart';

import '../../models/album_draft.dart';
import '../../theme/brand.dart';
import '../../utils/album_timeline.dart';

/// Step 1 in album mode: the album title and the songs, in order.
class AlbumStep extends StatelessWidget {
  const AlbumStep({
    super.key,
    required this.album,
    required this.titleController,
    required this.onAdd,
  });

  final AlbumDraft album;
  final TextEditingController titleController;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tracks = album.tracks;
    final hours = album.seconds >= 3600;
    final starts = trackStarts(tracks);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const Text('Album title', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: titleController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Album name - Artist'),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text('Songs (${tracks.length})', style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            if (tracks.isNotEmpty)
              Text('Total ${formatStamp(album.seconds, hours: hours)}', style: const TextStyle(color: Brand.muted)),
          ],
        ),
        const SizedBox(height: 4),
        if (tracks.isNotEmpty)
          const Text('Hold and drag to reorder. Tap a name to rename it.',
              style: TextStyle(color: Brand.muted, fontSize: 12)),
        const SizedBox(height: 8),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tracks.length,
          onReorderItem: album.move,
          itemBuilder: (context, i) => Card(
            key: ValueKey('${tracks[i].path}#$i'),
            color: Brand.card,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Text(formatStamp(starts[i], hours: hours),
                  style: const TextStyle(color: Brand.sunoOrange, fontWeight: FontWeight.w700)),
              title: Text('${i + 1}. ${tracks[i].name}', maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(formatStamp(tracks[i].seconds), style: const TextStyle(color: Brand.muted)),
              onTap: () => _rename(context, i),
              trailing: IconButton(
                tooltip: 'Remove',
                icon: const Icon(Icons.close_rounded, color: Brand.muted),
                onPressed: () => album.remove(i),
              ),
            ),
          ),
        ),
        if (tracks.length < AlbumDraft.maxTracks)
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.library_music_rounded),
            label: Text(tracks.isEmpty ? 'Add your songs' : 'Add more songs'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Brand.cardBorder),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          tracks.length < 2
              ? 'Pick 2 or more songs. You can select several at once.'
              : 'The songs play back to back in this order. Timestamps go into your YouTube description, so viewers can jump to any song.',
          style: const TextStyle(color: Brand.muted, fontSize: 12),
        ),
      ],
    );
  }

  Future<void> _rename(BuildContext context, int i) async {
    final field = TextEditingController(text: album.tracks[i].name);
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Song name'),
        content: TextField(controller: field, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, field.text), child: const Text('Save')),
        ],
      ),
    );
    field.dispose();
    if (name != null) album.rename(i, name);
  }
}
