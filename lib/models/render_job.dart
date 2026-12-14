import 'frame_options.dart';
import 'lyric_line.dart';
import 'style/lyric_motion.dart';
import 'style/text_position.dart';
import 'style/video_style.dart';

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
    this.style = const VideoStyle(),
    this.previewStart,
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

  /// Fonts, colours, wave style and lyric motion (Pro).
  final VideoStyle style;

  /// Set for a short preview clip: where in the song it starts (seconds).
  final double? previewStart;

  /// Length of a preview clip.
  static const previewSeconds = 10.0;

  bool get isPreview => previewStart != null;

  bool get isSlideshow => imagePaths.length > 1;
  bool get hasLyrics => lyrics.isNotEmpty;

  /// Darken the parts of the picture that have the wave or lyrics on top.
  bool get shadeBottom => waveform || (hasLyrics && style.position == TextPosition.bottom);
  bool get shadeTop => hasLyrics && style.position == TextPosition.top;
  bool get shadeMiddle => hasLyrics && style.position == TextPosition.middle;

  /// Pictures per second. A still image only needs 2; moving things need more.
  int get fps {
    if (waveform) return 20; // smooth enough, 17% fewer frames than 24
    if (hasLyrics && style.motion != LyricMotion.none) return 20; // smooth animation
    if (isSlideshow) return 12; // smooth crossfades
    if (hasLyrics) return 10; // lyrics appear within 0.1s of the beat
    return 2;
  }
}
