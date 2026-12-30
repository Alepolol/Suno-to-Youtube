import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/screens/about/about_screen.dart';
import 'package:suno_to_youtube/screens/pro/founder_section.dart';
import 'package:suno_to_youtube/services/pro_status.dart';
import 'package:suno_to_youtube/theme/brand.dart';

Widget app(Widget child) => MaterialApp(theme: Brand.theme(), home: Scaffold(body: child));

void main() {
  testWidgets('free users no longer see "Have a founder code?" on the Pro screen', (t) async {
    SharedPreferences.setMockInitialValues({'launch_check_v1': true});
    await ProStatus.instance.load();
    await t.pumpWidget(app(const FounderSection()));
    expect(find.textContaining('founder code'), findsNothing);
    expect(find.text('Founding tester'), findsNothing);
  });

  testWidgets('founders still see their thank-you card', (t) async {
    SharedPreferences.setMockInitialValues({'founding_tester': true});
    await ProStatus.instance.load();
    await t.pumpWidget(app(const FounderSection()));
    expect(find.text('Founding tester'), findsOneWidget);
  });

  testWidgets('long-press Get help in About opens the founder code box', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'launch_check_v1': true});
    await ProStatus.instance.load();
    await t.pumpWidget(MaterialApp(theme: Brand.theme(), home: const AboutScreen()));
    expect(find.text('Rate OptiRender'), findsOneWidget);
    expect(find.text('Share OptiRender'), findsOneWidget);
    await t.tap(find.text('Get help')); // a normal tap still just copies the email
    await t.pump();
    expect(find.text('Founder code'), findsNothing);
    await t.longPress(find.text('Get help'));
    await t.pumpAndSettle();
    expect(find.text('Founder code'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'optimist founder 67');
    await t.tap(find.text('Unlock'));
    await t.pumpAndSettle();
    expect(ProStatus.instance.isFounder, isTrue);
  });
}
