import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/config/edition.dart';
import 'package:suno_to_youtube/config/licences.dart';
import 'package:suno_to_youtube/config/privacy_policy.dart';
import 'package:suno_to_youtube/theme/brand.dart';
import 'package:suno_to_youtube/widgets/step_header.dart';

void main() {
  testWidgets('i button leads to the privacy policy and it scrolls to the end', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: Brand.theme(),
      home: const Scaffold(body: StepHeader(step: 0, total: 4, title: 'Your song', subtitle: 'Pick')),
    ));
    await t.tap(find.byTooltip('About and privacy'));
    await t.pumpAndSettle();
    await t.tap(find.text('Privacy policy'));
    await t.pumpAndSettle();
    expect(find.text(privacySummary), findsOneWidget);
    await t.scrollUntilVisible(find.text(privacySections.last.$1), 300);
    expect(t.takeException(), isNull);
  });

  testWidgets('FFmpeg is credited with its licence', (t) async {
    registerLicences();
    final all = await t.runAsync(() => LicenseRegistry.licenses.where((l) => l.packages.contains('FFmpeg')).toList());
    final text = all!.expand((l) => l.paragraphs).map((p) => p.text).join(' ');
    expect(text, contains('n8.1.3'));
    expect(text, contains('LESSER GENERAL PUBLIC LICENSE'));
  });

  test('this branch sells Pro (tester switch off)', () => expect(kTesterEdition, isFalse));
}
