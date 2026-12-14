import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/services/pro_trial.dart';

void main() {
  test('3 free Pro videos, then 1 a week', () async {
    SharedPreferences.setMockInitialValues({});
    final t = ProTrial.instance;
    var clock = DateTime(2026, 12, 15, 10);
    t.now = () => clock;
    await t.load();

    expect(t.starterLeft, 3);
    expect(t.status, '3 free Pro videos to try');
    for (var i = 0; i < 3; i++) {
      expect(t.available, isTrue);
      await t.use();
    }
    expect(t.starterLeft, 0);

    // Welcome batch used: the weekly one is ready straight away.
    expect(t.available, isTrue);
    expect(t.status, '1 free Pro video this week');
    await t.use();
    expect(t.available, isFalse);
    expect(t.status, 'Next free Pro video in 7 days');

    clock = clock.add(const Duration(days: 6, hours: 23));
    expect(t.available, isFalse);
    expect(t.status, 'Next free Pro video in 1 day');

    clock = clock.add(const Duration(hours: 1));
    expect(t.available, isTrue);

    // Survives an app restart.
    await t.use();
    await t.load();
    expect(t.available, isFalse);
    expect(t.starterLeft, 0);

    await t.reset();
    expect(t.starterLeft, 3);
  });
}
