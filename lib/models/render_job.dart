import 'frame_options.dart';
import 'lyric_line.dart';
import 'style/beat_style.dart';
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
    this.zoom = false,
    this.beat,
    this.titleCard = false,
    this.lyrics = const [],
    this.style = const VideoStyle(),
    this.backgroundVideos = const [],
    this.audioStart = 0,
    this.clipSeconds,
    this.isShorts = false,
    this.albumTracks = const [],
    this.albumSeconds = 0,
  });

  /// Album mode: the songs to join, in order (empty = a single song).
  /// [lyrics] then holds the song names shown as each one plays.
  final List<String> albumTracks;
  final double albumSeconds;
  bool get isAlbum => albumTracks.isNotEmpty;

  /// Shorts version: where in the song it starts, and how long it is.
  /// Normal videos use the whole song (0 and null).
  final double audioStart;
  final double? clipSeconds;
  final bool isShorts;

  /// The same video as a vertical Shorts clip of part of the song.
  RenderJob asShorts({required double start, required double length, required List<LyricLine> lyrics}) => RenderJob(
        audioPath: audioPath,
        imagePaths: imagePaths,
        title: title,
        shape: VideoShape.portrait,
        fit: fit,
        waveform: waveform,
        zoom: zoom,
        beat: beat,
        titleCard: titleCard,
        lyrics: lyrics,
        style: style,
        backgroundVideos: backgroundVideos,
        audioStart: start,
        clipSeconds: length,
        isShorts: true,
      );

  final String audioPath;

  /// One picture = still cover. Several = slideshow (Pro).
  final List<String> imagePaths;

  final String title;
  final VideoShape shape;
  final FitStyle fit;

  /// Animated sound wave along the bottom (free; its styles are Pro).
  final bool waveform;

  /// Moving picture: slow zoom in and out (Pro).
  final bool zoom;

  /// Picture moves with the beat (Pro). Null = off.
  final BeatStyle? beat;

  /// Song name + artist shown for the first seconds (free).
  final bool titleCard;

  /// Timed lyric lines (Pro). Empty = no lyrics.
  final List<LyricLine> lyrics;

  /// Fonts, colours, wave style and lyric motion (Pro).
  final VideoStyle style;

  /// Video clips playing behind the song (Pro), in order, looping.
  /// Empty = a picture background. [imagePaths] then holds the first
  /// clip's still frame, used to size the frame.
  final List<String> backgroundVideos;

  bool get hasVideo => backgroundVideos.isNotEmpty;
  bool get isSlideshow => !hasVideo && imagePaths.length > 1;
  bool get hasLyrics => lyrics.isNotEmpty;

  /// Uses any Pro extra (for free users this spends a free Pro video).
  /// Sound wave and title card are free in their normal look. Giving them
  /// a Pro style does count, so the style really ends up in the video.
  bool get usesPro => hasLyrics || isSlideshow || zoom || beat != null || hasVideo || _styled;
  bool get _styled => (waveform || titleCard) && style != const VideoStyle();

  /// Darken the parts of the picture that have the wave or lyrics on top.
  bool get shadeBottom => waveform || (hasLyrics && _lyricZone == TextPosition.bottom);
  bool get shadeTop => hasLyrics && _lyricZone == TextPosition.top;
  bool get shadeMiddle => hasLyrics && _lyricZone == TextPosition.middle;

  /// Which part of the frame the lyrics are in (for the darkening behind
  /// them). Dragged lyrics count as the zone they ended up in.
  TextPosition get _lyricZone {
    final y = style.lyricY;
    if (y == null) return style.position;
    return y < 0.35 ? TextPosition.top : (y > 0.62 ? TextPosition.bottom : TextPosition.middle);
  }

  /// Pictures per second. A still image only needs 2; moving things need more.
  int get fps {
    if (hasVideo) return 30; // keeps the video's motion smooth
    if (beat != null) return 24; // beat hits are short, so they need more frames
    if (waveform || zoom) return 20; // smooth enough, 17% fewer frames than 24
    if (hasLyrics && style.motion != LyricMotion.none) return 20; // smooth animation
    if (isSlideshow) return 12; // smooth crossfades
    if (hasLyrics) return 10; // lyrics appear within 0.1s of the beat
    return 2;
  }
}
