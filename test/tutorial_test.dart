import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/screens/tutorial/tutorial_screen.dart';
import 'package:suno_to_youtube/screens/wizard_screen.dart';
import 'package:suno_to_youtube/screens/tutorial/tutorial_slides.dart';
import 'package:suno_to_youtube/services/tutorial_seen.dart';
import 'package:suno_to_youtube/theme/brand.dart';
import 'package:suno_to_youtube/widgets/step_header.dart';

/// A blank screen to launch the tutorial from, like the wizard does.
Future<BuildContext> host(WidgetTester t) async {
  late BuildContext ctx;
  await t.pumpWidget(MaterialApp(
    theme: Brand.theme(),
    home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold(body: Text('home'));
    }),
  ));
  return ctx;
}

void main() {
  final first = tutorialSlides.first.title;
  final last = tutorialSlides.last.title;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows on first launch, then never again', (t) async {
    final ctx = await host(t);
    TutorialScreen.maybeShow(ctx);
    await t.pumpAndSettle();
    expect(find.text(first), findsOneWidget);
    expect(await TutorialSeen.isSeen(), isTrue);

    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.text(first), findsNothing);
    expect(find.text('home'), findsOneWidget);

    TutorialScreen.maybeShow(ctx);
    await t.pumpAndSettle();
    expect(find.text(first), findsNothing);
  });

  testWidgets('a phone that already saw it skips it', (t) async {
    SharedPreferences.setMockInitialValues({TutorialSeen.key: true});
    final ctx = await host(t);
    TutorialScreen.maybeShow(ctx);
    await t.pumpAndSettle();
    expect(find.text(first), findsNothing);
  });

  testWidgets('Next walks every slide, the last button closes it', (t) async {
    final ctx = await host(t);
    TutorialScreen.open(ctx);
    await t.pumpAndSettle();
    for (var i = 0; i < tutorialSlides.length - 1; i++) {
      expect(find.text(tutorialSlides[i].title), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
    }
    expect(find.text(last), findsOneWidget);
    expect(find.text('Skip'), findsNothing, reason: 'no Skip on the last slide');
    await t.tap(find.text(TutorialScreen.doneLabel));
    await t.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.text(last), findsNothing);
  });

  testWidgets('swiping moves between slides', (t) async {
    final ctx = await host(t);
    TutorialScreen.open(ctx);
    await t.pumpAndSettle();
    await t.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text(tutorialSlides[1].title), findsOneWidget);
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
  });

  testWidgets('one dot per slide', (t) async {
    final ctx = await host(t);
    TutorialScreen.open(ctx);
    await t.pumpAndSettle();
    for (var i = 0; i < tutorialSlides.length; i++) {
      expect(find.byKey(ValueKey('dot_$i')), findsOneWidget);
    }
    expect(find.byKey(ValueKey('dot_${tutorialSlides.length}')), findsNothing);
  });

  testWidgets('replay from the i button, even after it was seen', (t) async {
    SharedPreferences.setMockInitialValues({TutorialSeen.key: true});
    await t.pumpWidget(MaterialApp(
      theme: Brand.theme(),
      home: const Scaffold(body: StepHeader(step: 0, total: 4, title: 'Your song', subtitle: 'Pick')),
    ));
    await t.tap(find.byTooltip('About and privacy'));
    await t.pumpAndSettle();
    await t.tap(find.text('How it works'));
    await t.pumpAndSettle();
    expect(find.text(first), findsOneWidget);
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('every slide fits a small phone (text size $scale)', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final ctx = await host(t);
      TutorialScreen.open(ctx);
      await t.pumpAndSettle();
      for (var i = 0; i < tutorialSlides.length; i++) {
        expect(t.takeException(), isNull, reason: 'slide $i overflowed');
        if (i < tutorialSlides.length - 1) {
          await t.tap(find.text('Next'));
          await t.pumpAndSettle();
        }
      }
      expect(find.text(TutorialScreen.doneLabel), findsOneWidget);
    });
  }

  testWidgets('the app opens the tutorial on first launch, then the song step', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.625;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: Brand.theme(), home: const WizardScreen()));
    await t.pumpAndSettle();
    expect(find.text(first), findsOneWidget);
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.text('Your song'), findsOneWidget);
  });

  test('slides are short, plain and have no em dashes', () {
    expect(tutorialSlides.length, inInclusiveRange(3, 5));
    final steps = tutorialSlides.map((s) => s.step).whereType<int>().toList();
    expect(steps, [1, 2, 3, 4], reason: 'one slide per wizard step, in order');
    for (final s in tutorialSlides) {
      final all = [s.title, s.body, ...s.tags].join(' ');
      expect(all.contains('\u2014'), isFalse, reason: s.title);
      expect(s.body.length, lessThan(220), reason: '${s.title} is too long to read at a glance');
    }
  });
}
