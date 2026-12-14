import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/screens/pro/paywall_screen.dart';
import 'package:suno_to_youtube/screens/steps/extras_step.dart';
import 'package:suno_to_youtube/screens/wizard_screen.dart';
import 'package:suno_to_youtube/theme/brand.dart';

Widget app(Widget home) => MaterialApp(theme: Brand.theme(), home: home);

void main() {
  setUp(() {});
  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.625;
  }

  testWidgets('wizard opens', (t) async {
    await phone(t);
    await t.pumpWidget(app(const WizardScreen()));
    expect(find.text('Your song'), findsOneWidget);
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
  });

  for (final pro in [false, true]) {
    testWidgets('extras pro=$pro', (t) async {
      await phone(t);
      await t.pumpWidget(app(Scaffold(body: Padding(padding: const EdgeInsets.all(20),
          child: ExtrasStep(isPro: pro, waveform: true, onWaveform: (_) {}, onLocked: () {})))));
      expect(find.text('Sound wave'), findsOneWidget);
    });
  }

  testWidgets('paywall', (t) async {
    await phone(t);
    await t.pumpWidget(app(const PaywallScreen()));
    expect(find.text('Lyric videos'), findsOneWidget);
  });
}
