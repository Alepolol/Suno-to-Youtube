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
import '../../services/pro_status.dart';
import '../../services/render/main_command.dart';
import '../../services/pro_trial.dart';
import '../../theme/brand.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/style/choice_row.dart';
import '../../widgets/style/frame_size.dart';
import '../../widgets/style/preset_card.dart';
import '../../widgets/style/style_preview.dart';
import '../pro/paywall_screen.dart';

/// Pick a preset or mix your own look, with a live preview on top.
/// Free users can try everything in the preview; using it needs Pro.
class StyleScreen extends StatefulWidget {
  const StyleScreen({super.key, required this.draft});
  final VideoDraft draft;

  static Future<void> open(BuildContext context, VideoDraft draft) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => StyleScreen(draft: draft)));

  @override
  State<StyleScreen> createState() => _StyleScreenState();
}

class _StyleScreenState extends State<StyleScreen> {
  (int, int)? _size;

  VideoDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    final cover = d.cover;
    if (cover != null) {
      videoFrameSize(cover.stillPath, d.shape).then((s) {
        if (mounted) setState(() => _size = s);
      });
    }
  }

  /// A real line from the song if there is one, else a sample.
  String get _lyric {
    for (final l in d.lyrics) {
      if (l.text.trim().split(' ').length >= 4) return l.text;
    }
    return 'Your lyrics will look like this';
  }

  void _set(VideoStyle s) => d.setStyle(s);

  /// After a drag: if the lyrics were let go close to Top, Middle or
  /// Bottom, snap to that exact spot (so the usual positions stay easy).
  void _snapLyrics(int frameHeight) {
    final y = d.style.lyricY;
    if (y == null) return;
    for (final p in TextPosition.values) {
      final band = lyricBand(frameHeight, aboveWaveform: d.waveform, position: p);
      final centre = (band.top + band.height / 2) / frameHeight;
      if ((y - centre).abs() < 0.04) {
        _set(d.style.copyWith(position: p, resetLyricY: true));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([d, ProStatus.instance, ProTrial.instance]),
      builder: (context, _) {
        final pro = ProStatus.instance.isPro || ProTrial.instance.available;
        final cover = d.cover;
        final size = _size;
        return Scaffold(
          appBar: AppBar(title: const Text('Style')),
          body: cover == null || size == null
              ? const Center(child: Text('Pick a cover first.'))
              : Column(
                  children: [
                    // The preview stays put; only the options below scroll,
                    // so every change shows up right away.
                    Container(
                      height: MediaQuery.sizeOf(context).height * 0.36,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      alignment: Alignment.center,
                      child: StylePreview(
                        imagePath: cover.stillPath,
                        frameSize: size,
                        fit: d.fit,
                        style: d.style,
                        waveform: d.waveform,
                        lyric: _lyric,
                        onLyricDrag: (y) => _set(d.style.copyWith(lyricY: y)),
                        onLyricDragEnd: () => _snapLyrics(size.$2),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('Drag the preview up or down to move the lyrics',
                          style: TextStyle(color: Brand.muted, fontSize: 12)),
                    ),
                    const Divider(height: 1, color: Brand.cardBorder),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                        children: [
                          if (!pro) _proBanner(),
                          const Text('Presets', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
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
                                  lyric: _lyric,
                                  onTap: () => _set(p.style),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Customise · ${VideoStyle.combinations} looks',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          const SizedBox(height: 10),
                          ..._customise(),
                        ],
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: cover == null
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: GradientButton(
                      label: pro ? 'Use this style' : 'Unlock styles with Pro',
                      onPressed: pro ? () => Navigator.pop(context) : () => PaywallScreen.open(context),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _proBanner() => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Brand.card, borderRadius: BorderRadius.circular(14)),
    child: const Text(
      'Try any style here for free. Styles go into your video with Pro.',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 13),
    ),
  );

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
        note: d.waveform ? null : 'Turn on Sound wave in Extras to use this.',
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
