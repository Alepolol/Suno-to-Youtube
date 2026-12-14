import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/config/edition.dart';
import 'package:suno_to_youtube/services/pro_status.dart';
import 'package:suno_to_youtube/widgets/tester_thanks_sheet.dart';

void main() {
  testWidgets('tester surprise shows once, then never again', (tester) async {
    SharedPreferences.setMockInitialValues({});
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold();
    })));

    TesterThanksSheet.maybeShow(ctx);
    await tester.pumpAndSettle();
    expect(find.text('Surprise!'), kTesterEdition ? findsOneWidget : findsNothing);
    if (!kTesterEdition) return;

    await tester.ensureVisible(find.text("Let's make something"));
    await tester.tap(find.text("Let's make something"));
    await tester.pumpAndSettle();
    expect(find.text('Surprise!'), findsNothing);

    TesterThanksSheet.maybeShow(ctx);
    await tester.pumpAndSettle();
    expect(find.text('Surprise!'), findsNothing);
  });

  test('tester edition means Pro for everyone', () {
    expect(ProStatus.instance.isPro, kTesterEdition ? isTrue : anything);
  });
}
