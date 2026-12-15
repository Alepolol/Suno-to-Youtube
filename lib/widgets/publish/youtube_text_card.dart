import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';
import '../../utils/youtube_text.dart';

/// Title, description and tags for YouTube, each one tap to copy.
/// The description is also copied by itself when you slide to publish.
class YoutubeTextCard extends StatelessWidget {
  const YoutubeTextCard({
    super.key,
    required this.text,
    required this.about,
    required this.onAboutChanged,
    required this.onCopy,
    required this.credit,
    required this.onCredit,
  });

  final YoutubeText text;

  /// "About this song" box; what's typed goes into the description.
  final TextEditingController about;
  final VoidCallback onAboutChanged;

  /// (what was copied, the text) e.g. ('Title', 'Song - Artist').
  final void Function(String what, String text) onCopy;

  /// Whether the description ends with a line about the app.
  final bool credit;
  final ValueChanged<bool> onCredit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Brand.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('YouTube text', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
            'Ready to paste into YouTube. The description is copied for you when you slide to publish.',
            style: TextStyle(color: Brand.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: about,
            onChanged: (_) => onAboutChanged(),
            minLines: 2,
            maxLines: 5,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'About this song (optional)',
              hintText: 'The story behind it, what it means to you...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 4),
          _CopyRow(label: 'Title', preview: text.title, onTap: () => onCopy('Title', text.title)),
          _CopyRow(
              label: 'Description',
              preview: text.description.split('\n').first,
              onTap: () => onCopy('Description', text.description)),
          _CopyRow(label: 'Tags', preview: text.tags, onTap: () => onCopy('Tags', text.tags)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Credit the app in the description', style: TextStyle(fontSize: 13)),
            value: credit,
            onChanged: onCredit,
          ),
        ],
      ),
    );
  }
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.label, required this.preview, required this.onTap});
  final String label;
  final String preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(width: 92, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
            Expanded(
              child: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Brand.muted)),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.copy_rounded, size: 18, color: Brand.sunoOrange),
          ],
        ),
      ),
    );
  }
}
