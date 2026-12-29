import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/screens/steps/song_step.dart';
import 'package:suno_to_youtube/services/free_album.dart';
import 'package:suno_to_youtube/services/pro_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final a = FreeAlbum.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await a.load();
    await ProStatus.instance.load();
    await ProStatus.instance.setPaid(false);
  });

  test('a new free user can make their first album', () {
    expect(a.used, isFalse);
    expect(a.allowed(isPro: false), isTrue);
    expect(a.status, '1 free album to try');
  });

  test('a failed or cancelled album does not use up the free one', () async {
    await a.afterRender(album: true, isPro: false, success: false);
    expect(a.used, isFalse);
    expect(a.allowed(isPro: false), isTrue);
  });

  test('a single song never uses up the free album', () async {
    await a.afterRender(album: false, isPro: false, success: true);
    expect(a.used, isFalse);
  });

  test('a successful album uses it, then the next album is blocked', () async {
    await a.afterRender(album: true, isPro: false, success: true);
    expect(a.used, isTrue);
    expect(a.allowed(isPro: false), isFalse);
    expect(a.status, 'Album mode is part of Pro');
  });

  test('the used free album survives an app restart', () async {
    await a.afterRender(album: true, isPro: false, success: true);
    await a.load(); // app opened again
    expect(a.allowed(isPro: false), isFalse);
  });

  test('Pro users stay unlimited and an album by Pro does not count', () async {
    await ProStatus.instance.setPaid(true);
    final pro = ProStatus.instance.isPro;
    for (var i = 0; i < 3; i++) {
      expect(a.allowed(isPro: pro), isTrue);
      await a.afterRender(album: true, isPro: pro, success: true);
    }
    expect(a.used, isFalse);
  });

  test('founders stay unlimited, even after using the free album', () async {
    await a.afterRender(album: true, isPro: false, success: true);
    expect(await ProStatus.instance.redeemFounderCode(ProStatus.founderCode), isTrue);
    expect(a.allowed(isPro: ProStatus.instance.isPro), isTrue);
  });

  test('a user who cancels Pro after their free album is blocked again', () async {
    await a.afterRender(album: true, isPro: false, success: true);
    await ProStatus.instance.setPaid(true);
    expect(a.allowed(isPro: ProStatus.instance.isPro), isTrue);
    await ProStatus.instance.setPaid(false);
    expect(a.allowed(isPro: ProStatus.instance.isPro), isFalse);
  });

  test('preview reset gives the free album back', () async {
    await a.afterRender(album: true, isPro: false, success: true);
    await a.reset();
    expect(a.allowed(isPro: false), isTrue);
  });

  testWidgets('song screen shows a lock and the note once the free album is used', (tester) async {
    Widget screen({required bool locked, String? note}) => MaterialApp(
      home: Scaffold(
        body: SongStep(
          audio: null,
          titleController: TextEditingController(),
          onPick: () {},
          onCopyTitle: () {},
          onAlbumMode: (_) {},
          albumLocked: locked,
          albumNote: note,
        ),
      ),
    );

    await tester.pumpWidget(screen(locked: false, note: '1 free album to try'));
    expect(find.byIcon(Icons.album_rounded), findsOneWidget);
    expect(find.text('1 free album to try'), findsOneWidget);

    await tester.pumpWidget(screen(locked: true, note: 'Album mode is part of Pro'));
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    expect(find.text('Album mode is part of Pro'), findsOneWidget);

    await tester.pumpWidget(screen(locked: false)); // Pro: no note
    expect(find.byKey(const ValueKey('album-note')), findsNothing);
  });
}
