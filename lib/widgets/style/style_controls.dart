import 'package:material_ui/material_ui.dart';

import '../../models/style/color_theme.dart';
import '../../models/style/lyric_effect.dart';
import '../../models/style/lyric_font.dart';
import '../../models/style/lyric_motion.dart';
import '../../models/style/presets.dart';
import '../../models/style/text_position.dart';
import '../../models/style/video_style.dart';
import '../../models/style/wave_style.dart';
import '../../models/video_draft.dart';
import '../../theme/brand.dart';
import 'choice_row.dart';
import 'frame_size.dart';
import 'preset_card.dart';

/// Every style choice (presets, fonts, effects, colours...), laid out to
/// sit under the live preview on the Extras step. Changes show in the
/// preview straight away. Free users can try everything; it goes into
/// the video with Pro.
class StyleControls extends StatefulWidget {
  const StyleControls({super.key, required this.draft, required this.pro});
  final VideoDraft draft;
  final bool pro;

  @override
  State<StyleControls> createState() => _StyleControlsState();
}

class _StyleControlsState extends State<StyleControls> {
  (int, int)? _size;
  String? _sizedFor;

  VideoDraft get d => widget.draft;

  void _set(VideoStyle s) => d.setStyle(s);

  /// Preset cards always show a line, so each look is easy to compare:
  /// a real line from the song if there is one, else a sample.
  String get _sample {
    for (final l in d.lyrics) {
      if (l.text.trim().split(' ').length >= 4) return l.text;
    }
    return 'Your lyrics will look like this';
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

  @override
  Widget build(BuildContext context) {
    _loadSize();
    final cover = d.cover;
    final size = _size;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        const Text('Style', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        if (!widget.pro)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Brand.card, borderRadius: BorderRadius.circular(14)),
            child: const Text(
              'Try any style on the preview for free. Styles go into your video with Pro.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
          ),
        if (cover != null && size != null) ...[
          const SizedBox(height: 12),
          const Text('Presets', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: StylePreset.all.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final p = StylePreset.all[i];
                return PresetCard(
                  preset: p,
                  selected: p.style == d.style,
                  imagePath: cover.stillPath,
                  frameSize: size,
                  fit: d.fit,
                  waveform: d.waveform,
                  lyric: _sample,
                  onTap: () => _set(p.style),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          'Customise · ${VideoStyle.combinations} looks',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        const SizedBox(height: 10),
        ..._customise(),
      ],
    );
  }

  List<Widget> _customise() {
    final s = d.style;
    Text label(String t) => Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600));
    return [
      ChoiceRow<LyricFont>(
        label: 'Lyric font',
        values: LyricFont.values,
        selected: s.font,
        chipOf: (f) => Text(f.label, style: TextStyle(fontFamily: f.family, fontSize: 15)),
        onSelect: (v) => _set(s.copyWith(font: v)),
      ),
      ChoiceRow<LyricEffect>(
        label: 'Text effect',
        values: LyricEffect.values,
        selected: s.effect,
        chipOf: (e) => label(e.label),
        onSelect: (v) => _set(s.copyWith(effect: v)),
      ),
      ChoiceRow<LyricMotion>(
        label: 'Lyric animation',
        values: LyricMotion.values,
        selected: s.motion,
        chipOf: (m) => label(m.label),
        onSelect: (v) => _set(s.copyWith(motion: v)),
      ),
      ChoiceRow<TextPosition>(
        label: 'Lyric position',
        values: TextPosition.values,
        selected: s.position,
        chipOf: (p) => label(p.label),
        onSelect: (v) => _set(s.copyWith(position: v, resetLyricY: true)),
      ),
      ChoiceRow<WaveStyle>(
        label: 'Wave style',
        note: d.waveform ? null : 'Picking one turns on Sound wave.',
        values: WaveStyle.values,
        selected: s.wave,
        chipOf: (w) => label(w.label),
        onSelect: (v) {
          _set(s.copyWith(wave: v));
          if (!d.waveform) d.setWaveform(true);
        },
      ),
      ChoiceRow<ColorTheme>(
        label: 'Colours',
        values: ColorTheme.all,
        selected: s.theme,
        chipOf: (t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
                gradient: LinearGradient(colors: [Color(0xFF000000 | t.waveStart), Color(0xFF000000 | t.waveEnd)]),
              ),
            ),
            const SizedBox(width: 6),
            label(t.label),
          ],
        ),
        onSelect: (v) => _set(s.copyWith(themeId: v.id)),
      ),
    ];
  }
}
