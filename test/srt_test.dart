import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';
import 'package:suno_to_youtube/utils/srt.dart';

void main() {
  test("Suno's timed lyrics become clean lyric lines", () {
    final cues = parseSrt(File('test/fixtures/suno_subs.srt').readAsStringSync());
    expect(cues.length, 63);
    expect(cues[3].start, closeTo(9.459, 0.001));
    final lines = linesFromSrt(cues, songSeconds: 192.12);
    final pasted = lyricLinesFrom(File('test/fixtures/suno_lyrics.txt').readAsStringSync());
    expect(lines.map((l) => l.text).toList(), pasted); // same lines as pasting
    expect(lines[1].text, 'Three in the morning, phone light on my face');
    expect(lines[1].start, closeTo(9.459, 0.001));
    for (var i = 1; i < lines.length; i++) {
      expect(lines[i].start, greaterThan(lines[i - 1].start));
      expect(lines[i - 1].end, lessThanOrEqualTo(lines[i].start + 0.001));
    }
  });
}
