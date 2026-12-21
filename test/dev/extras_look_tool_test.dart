// Dev tool: renders Step 3 to a PNG so the layout can be looked at.
// Skipped unless SHOT_OUT is set: SHOT_OUT=/tmp/shot flutter test test/dev/extras_look_tool_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/models/video_draft.dart';
import 'package:suno_to_youtube/screens/steps/extras_step.dart';
import 'package:suno_to_youtube/services/picker_service.dart';
import 'package:suno_to_youtube/theme/brand.dart';
import 'package:suno_to_youtube/widgets/style/live_preview.dart';
import 'package:suno_to_youtube/widgets/style/style_controls.dart';

void main() {
  final out = Platform.environment['SHOT_OUT'];
  testWidgets('extras step look', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(1080, 1500);
    t.view.devicePixelRatio = 2.625;
    final d = VideoDraft()..setCover(PickedFile(path: '$out/cover.jpg', name: 'cover.jpg'));
    d.setWaveform(true);
    final key = GlobalKey();
    Widget build() => MaterialApp(
          theme: Brand.theme(),
          home: Scaffold(
            body: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: const Color(0xFF0B0B0B),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ListenableBuilder(
                    listenable: d,
                    builder: (_, _) => ExtrasStep(
                      isPro: true,
                      waveform: d.waveform,
                      onWaveform: d.setWaveform,
                      onLocked: () {},
                      preview: LivePreview(draft: d),
                      styleSection: StyleControls(draft: d, pro: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    await t.runAsync(() async {
      await t.pumpWidget(build());
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await t.pump(const Duration(milliseconds: 500));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await t.pump();
      final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/extras.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    expect(find.byType(LivePreview), findsOneWidget);
  }, skip: out == null);
}
