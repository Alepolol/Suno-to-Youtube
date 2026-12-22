import 'package:material_ui/material_ui.dart';

import '../../models/style/text_position.dart';
import '../../models/video_draft.dart';
import '../../services/render/main_command.dart';
import '../../theme/brand.dart';
import 'frame_size.dart';
import 'style_preview.dart';

/// The big preview pinned to the top of the Extras step. Shows only what's
/// switched on: the cover, the sound wave if it's on, and a real lyric line
/// once lyrics are added. Dragging it up or down moves the lyrics.
class LivePreview extends StatefulWidget {
  const LivePreview({super.key, required this.draft});
  final VideoDraft draft;

  @override
  State<LivePreview> createState() => _LivePreviewState();
}

class _LivePreviewState extends State<LivePreview> {
  (int, int)? _size;
  String? _sizedFor;

  VideoDraft get d => widget.draft;

  /// A real line from the song (a longer one shows the style best).
  /// Empty when there are no lyrics, so none are drawn.
  String get _lyric {
    if (d.lyrics.isEmpty) return '';
    for (final l in d.lyrics) {
      if (l.text.trim().split(' ').length >= 4) return l.text;
    }
    return d.lyrics.first.text;
  }

  void _loadSize() {
    final cover = d.cover;
    final key = cover == null ? null : '${cover.stillPath}|${d.shape}';
    if (key == _sizedFor) return;
    _sizedFor = key;
    if (cover == null) return;
    videoFrameSize(cover.stillPath, d.shape).then((s) {
      if (mounted) setState(() => _size = s);
    });
  }

  /// After a drag: if the lyrics were let go close to Top, Middle or
  /// Bottom, snap to that exact spot (so the usual positions stay easy).
  void _snap(int frameHeight) {
    final y = d.style.lyricY;
    if (y == null) return;
    for (final p in TextPosition.values) {
      final band = lyricBand(frameHeight, aboveWaveform: d.waveform, position: p);
      final centre = (band.top + band.height / 2) / frameHeight;
      if ((y - centre).abs() < 0.04) {
        d.setStyle(d.style.copyWith(position: p, resetLyricY: true));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _loadSize();
    final cover = d.cover;
    final size = _size;
    if (cover == null || size == null) return const SizedBox.shrink();
    final lyric = _lyric;
    return Column(
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.28),
          child: Center(
            child: StylePreview(
              imagePath: cover.stillPath,
              frameSize: size,
              fit: d.fit,
              style: d.style,
              waveform: d.waveform,
              lyric: lyric,
              onLyricDrag: lyric.isEmpty ? null : (y) => d.setStyle(d.style.copyWith(lyricY: y)),
              onLyricDragEnd: () => _snap(size.$2),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text(
            lyric.isEmpty ? 'Your video, live. Switch things on below to see them.' : 'Drag the preview up or down to move the lyrics',
            style: const TextStyle(color: Brand.muted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
