// Dev tool: screenshots every tutorial slide with real fonts, so the slides
// can be shown before a build. Runs only with CAPTURE_OUT set.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/screens/tutorial/tutorial_screen.dart';
import 'package:suno_to_youtube/screens/tutorial/tutorial_slides.dart';
import 'package:suno_to_youtube/theme/brand.dart';

void main() {
  final out = Platform.environment['CAPTURE_OUT'];
  testWidgets('capture tutorial slides', (t) async {
    final fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await t.runAsync(() async {
      Future<void> load(String family, List<String> files) async {
        final loader = FontLoader(family);
        for (final f in files) {
          loader.addFont(Future.value(ByteData.sublistView(File('$fonts/$f').readAsBytesSync())));
        }
        await loader.load();
      }

      await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']);
      await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
    });
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: Brand.theme().copyWith(textTheme: Brand.theme().textTheme.apply(fontFamily: 'Roboto')),
        home: const TutorialScreen(),
      ),
    ));
    await t.pumpAndSettle();
    for (var i = 0; i < tutorialSlides.length; i++) {
      await t.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$out/slide$i.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
      if (i < tutorialSlides.length - 1) {
        await t.tap(find.text('Next'));
        await t.pumpAndSettle();
      }
    }
  }, skip: out == null);
}
