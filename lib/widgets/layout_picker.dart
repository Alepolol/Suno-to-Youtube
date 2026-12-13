import 'package:material_ui/material_ui.dart';

import '../services/frame_options.dart';

/// Lets you choose the video's shape (16:9, 9:16...) and how the picture
/// fills it (blur, black bars, zoom).
class LayoutPicker extends StatelessWidget {
  const LayoutPicker({
    super.key,
    required this.shape,
    required this.fit,
    required this.enabled,
    required this.onShape,
    required this.onFit,
  });

  final VideoShape shape;
  final FitStyle fit;
  final bool enabled;
  final ValueChanged<VideoShape> onShape;
  final ValueChanged<FitStyle> onFit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Video shape'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final s in VideoShape.values)
              ChoiceChip(
                label: Text(s.label),
                selected: s == shape,
                onSelected: enabled ? (_) => onShape(s) : null,
              ),
          ],
        ),
        // "Same as photo" never has empty space, so the fill choice is hidden.
        if (shape != VideoShape.original) ...[
          const SizedBox(height: 12),
          const Text('Fill empty space with'),
          const SizedBox(height: 6),
          SegmentedButton<FitStyle>(
            showSelectedIcon: false,
            segments: [
              for (final f in FitStyle.values)
                ButtonSegment(value: f, label: Text(f.label)),
            ],
            selected: {fit},
            onSelectionChanged: enabled ? (v) => onFit(v.first) : null,
          ),
        ],
        const SizedBox(height: 6),
        Text(
          _hint(shape),
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  String _hint(VideoShape s) => switch (s) {
        VideoShape.original => 'Video takes the exact shape of your photo. No bars.',
        VideoShape.landscape => 'Fills the screen when the phone is sideways.',
        VideoShape.portrait => 'Fills the screen when the phone is upright. '
            'Songs 3 minutes or shorter may show up as Shorts.',
        VideoShape.square => 'Square, like an album cover.',
        VideoShape.fourFive => 'Slightly tall, good for feeds.',
      };
}
