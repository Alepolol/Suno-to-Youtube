import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';

void main() {
  test('lyric strip stays inside the frame and is even-sized', () {
    for (final h in [1080, 1350, 1920]) {
      for (final wave in [true, false]) {
        final b = lyricBand(h, aboveWaveform: wave);
        expect(b.top, greaterThanOrEqualTo(0));
        expect(b.top + b.height, lessThanOrEqualTo(h));
        expect(b.height.isEven, isTrue);
      }
    }
  });

  test('lyric playlist fills gaps with blank and ends on blank', () {
    final p = buildLyricPlaylist([
      const LyricOverlay(imagePath: '/a.png', start: 2, end: 4),
      const LyricOverlay(imagePath: '/b.png', start: 4, end: 7),
    ], blankPath: '/blank.png', songSeconds: 10);
    expect(p.split('\n').where((l) => l.startsWith('duration')).toList(),
        ['duration 2.000', 'duration 2.000', 'duration 3.000', 'duration 3.000']);
    expect(p.trim().endsWith("file '/blank.png'"), isTrue);
  });
}
