import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/models/style/presets.dart';
import 'package:suno_to_youtube/models/style/video_style.dart';
import 'package:suno_to_youtube/widgets/style/style_preview.dart';

void main() {
  for (final p in StylePreset.all) {
    for (final animate in [false, true]) {
      testWidgets('${p.name} preview paints (animate: $animate)', (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Center(
            child: SizedBox(
              width: 240,
              child: StylePreview(
                imagePath: '/nonexistent.png',
                frameSize: (1080, 1920),
                fit: FitStyle.blur,
                style: p.style,
                waveform: true,
                lyric: 'I loved you most when you were dreaming',
                animate: animate,
              ),
            ),
          ),
        ));
        // Step through a whole animation loop.
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 450));
        }
        expect(tester.takeException(), isNull);
        expect(find.byType(StylePreview), findsOneWidget);
      });
    }
  }

  test('style round-trips through its saved text', () {
    for (final p in StylePreset.all) {
      expect(VideoStyle.decode(p.style.encode()), p.style);
    }
    expect(VideoStyle.decode('garbage'), const VideoStyle());
    expect(VideoStyle.combinations, greaterThan(1000));
  });

  test('preset names are unique', () {
    final names = StylePreset.all.map((p) => p.name).toSet();
    expect(names.length, StylePreset.all.length);
    expect(StylePreset.nameFor(StylePreset.all[3].style), StylePreset.all[3].name);
  });
}
