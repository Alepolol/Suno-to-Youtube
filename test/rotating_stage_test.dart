import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/utils/render_lines.dart';
import 'package:suno_to_youtube/widgets/publish/rotating_stage.dart';

Widget _wrap(Widget w) => MaterialApp(home: Scaffold(body: w));

void main() {
  testWidgets('main stage swaps lines every few seconds', (t) async {
    await t.pumpWidget(
      _wrap(
        const RotatingStage(
          stage: 'Making your video',
          percent: 40,
          rotate: true,
        ),
      ),
    );
    expect(find.text('${renderLines[0]}... 40%'), findsOneWidget);
    await t.pump(const Duration(seconds: renderLineSeconds));
    await t.pumpAndSettle();
    expect(find.text('${renderLines[1]}... 40%'), findsOneWidget);
  });

  testWidgets('short steps show as they are', (t) async {
    await t.pumpWidget(
      _wrap(
        const RotatingStage(
          stage: 'Drawing lyrics 3 of 40',
          percent: 7,
          rotate: false,
        ),
      ),
    );
    await t.pump(const Duration(seconds: renderLineSeconds));
    expect(find.text('Drawing lyrics 3 of 40... 7%'), findsOneWidget);
  });
}
