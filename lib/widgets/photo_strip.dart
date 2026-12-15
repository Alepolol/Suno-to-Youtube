import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../services/picker_service.dart';
import '../theme/brand.dart';

/// A row of photo thumbnails for the slideshow. The first is the cover
/// (can't be removed here; change it on the Cover step). Others have an X.
/// The last box adds another photo.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({
    super.key,
    required this.photos,
    required this.max,
    required this.onAdd,
    required this.onRemove,
    this.videos = false,
  });

  /// Video clips instead of photos (changes the wording and add icon).
  final bool videos;

  final List<PickedFile> photos;
  final int max;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final canAdd = photos.length < max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length + (canAdd ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              if (i == photos.length) return _AddBox(onTap: onAdd, videos: videos);
              return _Thumb(
                path: photos[i].stillPath,
                isCover: i == 0,
                onRemove: i == 0 ? null : () => onRemove(i),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          videos
              ? '${photos.length} of $max clips · they play in order, then start again'
              : '${photos.length} of $max photos · each shows for an equal part of the song',
          style: const TextStyle(color: Brand.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.path, required this.isCover, this.onRemove});
  final String path;
  final bool isCover;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(File(path), width: 76, height: 76, fit: BoxFit.cover),
        ),
        if (isCover)
          Positioned(
            left: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('Cover', style: TextStyle(fontSize: 10, color: Colors.white)),
            ),
          ),
        if (onRemove != null)
          Positioned(
            right: 2,
            top: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}

class _AddBox extends StatelessWidget {
  const _AddBox({required this.onTap, this.videos = false});
  final VoidCallback onTap;
  final bool videos;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Brand.sunoOrange, width: 1.5),
        ),
        child: Icon(videos ? Icons.video_call_rounded : Icons.add_photo_alternate_rounded, color: Brand.sunoOrange),
      ),
    );
  }
}
