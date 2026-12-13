import 'dart:io';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../services/video_maker.dart';

/// Shows roughly how the cover will look inside the 16:9 YouTube frame,
/// so you can choose blur or black bars before rendering.
class CoverPreview extends StatelessWidget {
  const CoverPreview({super.key, required this.imagePath, required this.style});

  final String imagePath;
  final BackgroundStyle style;

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (style == BackgroundStyle.blur)
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Image.file(file, fit: BoxFit.cover),
              )
            else
              const ColoredBox(color: Colors.black),
            Image.file(file, fit: BoxFit.contain),
          ],
        ),
      ),
    );
  }
}
