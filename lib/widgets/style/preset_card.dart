import 'package:material_ui/material_ui.dart';

import '../../models/frame_options.dart';
import '../../models/style/presets.dart';
import '../../theme/brand.dart';
import 'style_preview.dart';

/// A small still preview of a preset with its name underneath.
class PresetCard extends StatelessWidget {
  const PresetCard({
    super.key,
    required this.preset,
    required this.selected,
    required this.imagePath,
    required this.frameSize,
    required this.fit,
    required this.waveform,
    required this.lyric,
    required this.onTap,
  });

  final StylePreset preset;
  final bool selected;
  final String imagePath;
  final (int, int) frameSize;
  final FitStyle fit;
  final bool waveform;
  final String lyric;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 96,
        child: Column(
          children: [
            Container(
              height: 128,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                gradient: selected ? Brand.gradient : null,
                color: selected ? null : Brand.cardBorder,
              ),
              child: Center(
                child: StylePreview(
                  imagePath: imagePath,
                  frameSize: frameSize,
                  fit: fit,
                  style: preset.style,
                  waveform: waveform,
                  lyric: lyric,
                  animate: false,
                  cacheWidth: 240,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              preset.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
