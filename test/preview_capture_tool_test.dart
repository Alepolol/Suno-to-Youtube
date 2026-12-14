// Dev tool: screenshots the live preview widget so it can be compared with
// the real render. Runs only with CAPTURE_OUT and CAPTURE_IMG set.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/models/style/lyric_font.dart';
import 'package:suno_to_youtube/models/style/presets.dart';
import 'package:suno_to_youtube/widgets/style/style_preview.dart';

void main() {
  final out = Platform.environment['CAPTURE_OUT'];
  final img = Platform.environment['CAPTURE_IMG'];
  testWidgets('capture previews', (tester) async {
    await tester.runAsync(() async {
      for (final f in LyricFont.values) {
        final name = Directory('assets/fonts').listSync().map((e) => e.path).firstWhere((n) => n.contains('/${f.family}') && n.endsWith('.ttf'));
        await (FontLoader(f.family)..addFont(Future.value(ByteData.sublistView(File(name).readAsBytesSync())))).load();
      }
    });
    tester.view.physicalSize = const Size(270, 360);
    tester.view.devicePixelRatio = 1;
    for (final i in [0, 1, 2, 6, 11, 14]) {
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: StylePreview(
            imagePath: img!,
            frameSize: (1440, 1920),
            fit: FitStyle.crop,
            style: StylePreset.all[i].style,
            waveform: true,
            lyric: 'I loved you most when you were dreaming',
            animate: false,
          ),
        ),
      ));
      await tester.runAsync(() async {
        await precacheImage(FileImage(File(img)), tester.element(find.byKey(key)));
      });
      await tester.pump();
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$out/live$i.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
  }, skip: out == null);
}
