import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/services/app_links.dart';
import 'package:suno_to_youtube/services/review_prompt.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final r = ReviewPrompt.instance;
  var asks = 0;
  var onScreen = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    asks = 0;
    onScreen = true;
    r.ask = () async => asks++;
    r.onScreen = () => onScreen;
    r.pause = Duration.zero;
  });

  test('asks once, after the 2nd video, never again', () async {
    expect(await r.afterVideo(), isFalse); // 1st video
    expect(asks, 0);
    expect(await r.afterVideo(), isTrue); // 2nd video
    expect(asks, 1);
    for (var i = 0; i < 5; i++) {
      await r.afterVideo();
    }
    expect(asks, 1);
  });

  test('if they are in another app, it waits for a later video', () async {
    await r.afterVideo();
    onScreen = false;
    expect(await r.afterVideo(), isFalse);
    expect(asks, 0);
    onScreen = true;
    expect(await r.afterVideo(), isTrue);
    expect(asks, 1);
  });

  test('a review pop-up error never breaks anything', () async {
    r.ask = () async => throw Exception('Play Store missing');
    await r.afterVideo();
    expect(await r.afterVideo(), isTrue);
  });

  test('share text has the Play Store link', () {
    expect(AppLinks.shareText, contains('play.google.com/store/apps/details?id=com.optimistcreative.suno_to_youtube'));
  });
}
