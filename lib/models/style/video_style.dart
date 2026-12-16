import 'color_theme.dart';
import 'lyric_effect.dart';
import 'lyric_font.dart';
import 'lyric_motion.dart';
import 'text_position.dart';
import 'wave_style.dart';

/// One complete look for a video: every style part in one place.
/// Presets are just ready-made VideoStyles; "Customise" edits a copy.
class VideoStyle {
  const VideoStyle({
    this.font = LyricFont.clean,
    this.effect = LyricEffect.shadow,
    this.motion = LyricMotion.none,
    this.position = TextPosition.bottom,
    this.wave = WaveStyle.classic,
    this.themeId = 'white',
    this.lyricY,
  });

  /// Where the user dragged the lyrics, as a fraction of the video height
  /// (0 = top edge, 1 = bottom edge, measured to the middle of the lyrics).
  /// Null = use [position] (Top / Middle / Bottom).
  final double? lyricY;

  final LyricFont font;
  final LyricEffect effect;
  final LyricMotion motion;
  final TextPosition position;
  final WaveStyle wave;
  final String themeId;

  ColorTheme get theme => ColorTheme.byId(themeId);

  VideoStyle copyWith({
    LyricFont? font,
    LyricEffect? effect,
    LyricMotion? motion,
    TextPosition? position,
    WaveStyle? wave,
    String? themeId,
    double? lyricY,
    bool resetLyricY = false,
  }) =>
      VideoStyle(
        font: font ?? this.font,
        effect: effect ?? this.effect,
        motion: motion ?? this.motion,
        position: position ?? this.position,
        wave: wave ?? this.wave,
        themeId: themeId ?? this.themeId,
        lyricY: resetLyricY ? null : (lyricY ?? this.lyricY),
      );

  /// Short text form, used to remember the last style between app opens.
  String encode() => [
        font.name, effect.name, motion.name, position.name, wave.name, themeId,
        lyricY?.toStringAsFixed(3) ?? '',
      ].join('|');

  static VideoStyle decode(String? s) {
    final p = s?.split('|') ?? const [];
    if (p.length != 6 && p.length != 7) return const VideoStyle();
    T pick<T extends Enum>(List<T> values, String name, T fallback) =>
        values.firstWhere((v) => v.name == name, orElse: () => fallback);
    return VideoStyle(
      font: pick(LyricFont.values, p[0], LyricFont.clean),
      effect: pick(LyricEffect.values, p[1], LyricEffect.shadow),
      motion: pick(LyricMotion.values, p[2], LyricMotion.none),
      position: pick(TextPosition.values, p[3], TextPosition.bottom),
      wave: pick(WaveStyle.values, p[4], WaveStyle.classic),
      themeId: ColorTheme.byId(p[5]).id,
      lyricY: p.length == 7 ? double.tryParse(p[6]) : null,
    );
  }

  @override
  bool operator ==(Object other) => other is VideoStyle && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;

  /// How many different looks the parts can make (for the store listing).
  static int get combinations =>
      LyricFont.values.length *
      LyricEffect.values.length *
      LyricMotion.values.length *
      TextPosition.values.length *
      WaveStyle.values.length *
      ColorTheme.all.length;
}
