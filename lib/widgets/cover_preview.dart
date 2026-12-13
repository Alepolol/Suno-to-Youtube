import 'dart:io';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../services/frame_options.dart';

/// Shows roughly how the cover will look in the chosen frame shape,
/// so you can pick the layout before rendering.
class CoverPreview extends StatelessWidget {
  const CoverPreview({
    super.key,
    required this.imagePath,
    required this.shape,
    required this.fit,
  });

  final String imagePath;
  final VideoShape shape;
  final FitStyle fit;

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);
    final ratio = shape.ratio;

    // "Same as photo": just show the photo as it is.
    if (ratio == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 360),
          child: Image.file(file, fit: BoxFit.contain),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        // Keep tall shapes from taking over the whole screen.
        constraints: const BoxConstraints(maxHeight: 360),
        child: AspectRatio(
          aspectRatio: ratio,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (fit == FitStyle.blur)
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Image.file(file, fit: BoxFit.cover),
                  )
                else
                  const ColoredBox(color: Colors.black),
                Image.file(
                  file,
                  fit: fit == FitStyle.crop ? BoxFit.cover : BoxFit.contain,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
