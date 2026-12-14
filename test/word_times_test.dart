import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/lyric_align.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';
import 'package:suno_to_youtube/utils/word_times.dart';

void main() {
  test('fills missing words between heard ones, in order, inside the line', () {
    final r = resolveWordOffsets('a b c d e', [null, 1.0, null, null, 2.5], 4);
    expect(r.length, 5);
    expect(r[1], 1.0);
    expect(r[4], 2.5);
    for (var i = 1; i < r.length; i++) {
      expect(r[i], greaterThanOrEqualTo(r[i - 1]));
    }
    expect(r.first, 0);
    expect(r.last, lessThanOrEqualTo(4 * 0.85));
  });

  test('no word times: spread over the line', () {
    final r = resolveWordOffsets('I loved you most', null, 4);
    expect(r.first, 0);
    expect(r.length, 4);
    expect(r.last, lessThan(3.4));
  });

  test('bad or out-of-order times are tamed', () {
    final r = resolveWordOffsets('a b c', [3.0, 1.0, 99], 4);
    expect(r, [3.0, 3.0, 3.4]);
  });

  for (final lang in ['en', 'ms']) {
    test('real song ($lang): most words get heard times', () {
      final heard = [
        for (final w in jsonDecode(File('test/fixtures/heard_$lang.json').readAsStringSync()) as List)
          HeardWord((w as List)[0] as String, (w[1] as num).toDouble()),
      ];
      final lines = lyricLinesFrom(File('test/fixtures/lyrics_$lang.txt').readAsStringSync());
      final r = alignLyrics(lines, heard);
      expect(r.wordTimes.length, lines.length);
      var total = 0, hit = 0;
      for (var i = 0; i < lines.length; i++) {
        expect(r.wordTimes[i].length, lineWords(lines[i]).length);
        total += r.wordTimes[i].length;
        hit += r.wordTimes[i].where((t) => t != null).length;
      }
      // ignore: avoid_print
      print('$lang: $hit of $total words timed');
      expect(hit / total, greaterThan(0.6));
    });
  }
}
