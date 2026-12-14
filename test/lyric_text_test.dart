import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';

void main() {
  test('strips Suno tags and blank lines', () {
    final lines = lyricLinesFrom('[Intro]\n(soft engine hum)\nSeat back\n\n[Verse 1]\nParked out front\n');
    expect(lines, ['Seat back', 'Parked out front']);
  });

  test('times lines and caps long gaps', () {
    final t = timeLines(['a', 'b', 'c'], [1.0, 3.0, 20.0], lastEnd: 24.0);
    expect(t.map((l) => [l.start, l.end]).toList(), [
      [1.0, 3.0], // until next line
      [3.0, 13.0], // capped at 10s through the instrumental
      [20.0, 24.0], // last line ends at lastEnd
    ]);
  });
}
