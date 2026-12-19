import 'lyric_effect.dart';
import 'lyric_font.dart';
import 'lyric_motion.dart';
import 'text_position.dart';
import 'video_style.dart';
import 'wave_style.dart';

/// A named, ready-made look.
class StylePreset {
  const StylePreset(this.name, this.style);
  final String name;
  final VideoStyle style;

  static const all = [
    StylePreset('Original', VideoStyle()),
    StylePreset(
      'Ember Fire',
      VideoStyle(
        font: LyricFont.bold,
        effect: LyricEffect.glow,
        motion: LyricMotion.pop,
        wave: WaveStyle.bars,
        themeId: 'suno',
      ),
    ),
    StylePreset(
      'Karaoke Night',
      VideoStyle(
        font: LyricFont.clean,
        effect: LyricEffect.outline,
        motion: LyricMotion.karaoke,
        wave: WaveStyle.skyline,
        themeId: 'candy',
      ),
    ),
    StylePreset(
      'Sunset Drive',
      VideoStyle(
        font: LyricFont.script,
        effect: LyricEffect.shadow,
        motion: LyricMotion.fade,
        wave: WaveStyle.line,
        themeId: 'sunset',
      ),
    ),
    StylePreset(
      'Lo-fi Diary',
      VideoStyle(
        font: LyricFont.typewriter,
        effect: LyricEffect.box,
        motion: LyricMotion.typewriter,
        position: TextPosition.middle,
        wave: WaveStyle.led,
        themeId: 'white',
      ),
    ),
    StylePreset(
      'Big Poster',
      VideoStyle(
        font: LyricFont.poster,
        effect: LyricEffect.outline,
        motion: LyricMotion.slideUp,
        position: TextPosition.middle,
        wave: WaveStyle.classic,
        themeId: 'white',
      ),
    ),
    StylePreset(
      'Neon City',
      VideoStyle(
        font: LyricFont.retro,
        effect: LyricEffect.glow,
        motion: LyricMotion.fade,
        wave: WaveStyle.peaks,
        themeId: 'neon',
      ),
    ),
    StylePreset(
      'Ocean Calm',
      VideoStyle(
        font: LyricFont.clean,
        effect: LyricEffect.gradient,
        motion: LyricMotion.fade,
        wave: WaveStyle.line,
        themeId: 'ocean',
      ),
    ),
    StylePreset(
      'Golden Hour',
      VideoStyle(
        font: LyricFont.serif,
        effect: LyricEffect.shadow,
        motion: LyricMotion.slideUp,
        wave: WaveStyle.classic,
        themeId: 'gold',
      ),
    ),
    StylePreset(
      'Street Tag',
      VideoStyle(
        font: LyricFont.marker,
        effect: LyricEffect.outline,
        motion: LyricMotion.pop,
        wave: WaveStyle.bars,
        themeId: 'suno',
      ),
    ),
    StylePreset(
      'Comic Hype',
      VideoStyle(
        font: LyricFont.comic,
        effect: LyricEffect.outline,
        motion: LyricMotion.pop,
        position: TextPosition.top,
        wave: WaveStyle.skyline,
        themeId: 'gold',
      ),
    ),
    StylePreset(
      'Clean Ink',
      VideoStyle(
        font: LyricFont.clean,
        effect: LyricEffect.box,
        motion: LyricMotion.fade,
        wave: WaveStyle.classic,
        themeId: 'mono',
      ),
    ),
    StylePreset(
      'Headline',
      VideoStyle(
        font: LyricFont.bold,
        effect: LyricEffect.shadow,
        motion: LyricMotion.slideUp,
        position: TextPosition.top,
        wave: WaveStyle.line,
        themeId: 'white',
      ),
    ),
    StylePreset(
      'Candy Pop',
      VideoStyle(
        font: LyricFont.retro,
        effect: LyricEffect.gradient,
        motion: LyricMotion.pop,
        wave: WaveStyle.led,
        themeId: 'candy',
      ),
    ),
    StylePreset(
      'Love Letter',
      VideoStyle(
        font: LyricFont.script,
        effect: LyricEffect.glow,
        motion: LyricMotion.typewriter,
        position: TextPosition.middle,
        wave: WaveStyle.line,
        themeId: 'sunset',
      ),
    ),
    StylePreset(
      'Stage Lights',
      VideoStyle(
        font: LyricFont.poster,
        effect: LyricEffect.glow,
        motion: LyricMotion.karaoke,
        wave: WaveStyle.bars,
        themeId: 'neon',
      ),
    ),
    StylePreset(
      'Old Film',
      VideoStyle(
        font: LyricFont.typewriter,
        effect: LyricEffect.shadow,
        motion: LyricMotion.fade,
        wave: WaveStyle.peaks,
        themeId: 'gold',
      ),
    ),
    StylePreset(
      'Deep Blue',
      VideoStyle(
        font: LyricFont.serif,
        effect: LyricEffect.gradient,
        motion: LyricMotion.slideUp,
        position: TextPosition.middle,
        wave: WaveStyle.skyline,
        themeId: 'ocean',
      ),
    ),
    StylePreset(
      'Sing Along',
      VideoStyle(
        font: LyricFont.clean,
        effect: LyricEffect.box,
        motion: LyricMotion.karaoke,
        wave: WaveStyle.classic,
        themeId: 'suno',
      ),
    ),
    StylePreset(
      'Kinetic',
      VideoStyle(
        font: LyricFont.poster,
        effect: LyricEffect.shadow,
        motion: LyricMotion.kinetic,
        wave: WaveStyle.bars,
        themeId: 'suno',
      ),
    ),
    StylePreset(
      'Kinetic Neon',
      VideoStyle(
        font: LyricFont.clean,
        effect: LyricEffect.glow,
        motion: LyricMotion.kinetic,
        wave: WaveStyle.led,
        themeId: 'neon',
      ),
    ),
    StylePreset(
      'Minimal',
      VideoStyle(
        font: LyricFont.clean,
        effect: LyricEffect.shadow,
        motion: LyricMotion.fade,
        position: TextPosition.middle,
        wave: WaveStyle.led,
        themeId: 'white',
      ),
    ),
    StylePreset(
      'Neon Sign',
      VideoStyle(font: LyricFont.neon, effect: LyricEffect.glow, motion: LyricMotion.fade,
          position: TextPosition.middle, wave: WaveStyle.line, themeId: 'retro'),
    ),
    StylePreset(
      'Groovy',
      VideoStyle(font: LyricFont.groovy, effect: LyricEffect.shadow, motion: LyricMotion.kinetic,
          wave: WaveStyle.peaks, themeId: 'sunset'),
    ),
    StylePreset(
      'Arcade',
      VideoStyle(font: LyricFont.pixel, effect: LyricEffect.box, motion: LyricMotion.typewriter,
          position: TextPosition.middle, wave: WaveStyle.led, themeId: 'neon'),
    ),
    StylePreset(
      'Magazine',
      VideoStyle(font: LyricFont.elegant, effect: LyricEffect.shadow, motion: LyricMotion.slideUp,
          position: TextPosition.top, wave: WaveStyle.line, themeId: 'gold'),
    ),
    StylePreset(
      'Block Party',
      VideoStyle(font: LyricFont.street, effect: LyricEffect.outline, motion: LyricMotion.pop,
          wave: WaveStyle.bars, themeId: 'fire'),
    ),
    StylePreset(
      'Playground',
      VideoStyle(font: LyricFont.playful, effect: LyricEffect.outline, motion: LyricMotion.karaoke,
          wave: WaveStyle.skyline, themeId: 'candy'),
    ),
    StylePreset(
      'Notebook',
      VideoStyle(font: LyricFont.brush, effect: LyricEffect.shadow, motion: LyricMotion.kinetic,
          position: TextPosition.middle, wave: WaveStyle.line, themeId: 'forest'),
    ),
    StylePreset(
      'Heavy',
      VideoStyle(font: LyricFont.chunky, effect: LyricEffect.gradient, motion: LyricMotion.pop,
          position: TextPosition.middle, wave: WaveStyle.classic, themeId: 'fire'),
    ),
  ];

  /// The preset's name if [style] matches one, else null (a custom mix).
  static String? nameFor(VideoStyle style) {
    for (final p in all) {
      if (p.style == style) return p.name;
    }
    return null;
  }
}
