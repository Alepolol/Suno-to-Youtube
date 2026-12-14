import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/style/lyric_motion.dart';
import 'package:suno_to_youtube/services/render/lyric_motion_plan.dart';

void main() {
  const text = 'I loved you most when you were dreaming';

  for (final m in LyricMotion.values) {
    for (final secs in [0.3, 0.7, 2.0, 6.5]) {
      test('${m.name} ${secs}s adds up and stays in order', () {
        final plan = planMotion(m, text, secs);
        final total = plan.fold<double>(0, (a, f) => a + f.duration);
        expect(total, closeTo(secs, 0.001));
        var t = 0.0;
        for (final f in plan) {
          expect(f.offset, closeTo(t, 0.001));
          expect(f.duration, greaterThan(0));
          t += f.duration;
        }
        expect(plan.length, lessThanOrEqualTo(25));
      });
    }
  }

  test('karaoke ends with every word lit', () {
    final plan = planMotion(LyricMotion.karaoke, text, 4);
    expect(plan.last.state.sungWords, 8);
    expect(plan.first.state.sungWords, 1);
  });

  test('typewriter ends with the whole line', () {
    final plan = planMotion(LyricMotion.typewriter, text, 4);
    final last = plan.lastWhere((f) => f.state.chars != null);
    expect(last.state.chars, text.length);
  });
}
