import 'frame_options.dart';
import 'lyric_line.dart';

/// Everything the video maker needs to know about one video.
class RenderJob {
  const RenderJob({
    required this.audioPath,
    required this.imagePaths,
    required this.title,
    required this.shape,
    required this.fit,
    this.waveform = false,
    this.lyrics = const [],
  });

  final String audioPath;

  /// One picture = still cover. Several = slideshow (Pro).
  final List<String> imagePaths;

  final String title;
  final VideoShape shape;
  final FitStyle fit;

  /// Animated sound wave along the bottom (Pro).
  final bool waveform;

  /// Timed lyric lines (Pro). Empty = no lyrics.
  final List<LyricLine> lyrics;

  bool get isSlideshow => imagePaths.length > 1;
  bool get hasLyrics => lyrics.isNotEmpty;

  /// Darken the bottom of the picture when something sits on top of it.
  bool get needsShade => waveform || hasLyrics;

  /// Pictures per second. A still image only needs 2; moving things need more.
  int get fps {
    if (waveform) return 20; // smooth enough, 17% fewer frames than 24
    if (isSlideshow) return 12; // smooth crossfades
    if (hasLyrics) return 10; // lyrics appear within 0.1s of the beat
    return 2;
  }
}
