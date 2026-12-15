import 'package:material_ui/material_ui.dart';

import '../../models/frame_options.dart';
import '../../services/picker_service.dart';
import '../../widgets/cover_preview.dart';
import '../../widgets/layout_picker.dart';
import '../../widgets/pick_tile.dart';

/// Step 2: choose the cover picture and the layout.
class CoverStep extends StatelessWidget {
  const CoverStep({
    super.key,
    required this.image,
    required this.shape,
    required this.fit,
    required this.onPick,
    required this.onShape,
    required this.onFit,
  });

  final PickedFile? image;
  final VideoShape shape;
  final FitStyle fit;
  final VoidCallback onPick;
  final ValueChanged<VideoShape> onShape;
  final ValueChanged<FitStyle> onFit;

  @override
  Widget build(BuildContext context) {
    final picked = image;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        PickTile(
          icon: picked?.isVideo ?? false ? Icons.videocam_rounded : Icons.image_rounded,
          title: picked?.name ?? 'Choose a cover',
          subtitle: picked == null
              ? 'Any photo or artwork, or a video (Pro)'
              : picked.isVideo
                  ? 'Video plays behind your song (Pro). Tap to change'
                  : 'Tap to change',
          picked: picked != null,
          onTap: onPick,
        ),
        if (picked != null) ...[
          const SizedBox(height: 20),
          CoverPreview(imagePath: picked.stillPath, shape: shape, fit: fit),
          const SizedBox(height: 20),
          LayoutPicker(
            shape: shape,
            fit: fit,
            enabled: true,
            onShape: onShape,
            onFit: onFit,
          ),
        ],
      ],
    );
  }
}
