import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/lyric_align.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';
import 'package:suno_to_youtube/utils/srt.dart';

/// Scores AI sync against Suno's own exact timing (the answer key comes
/// from each song's .m4a). The "heard" fixtures are what the app's AI
/// produces (tiny model, word mode, DTW timing with its 0.28 s correction).
/// Guards against changes that quietly make sync worse.
void main() {
  for (final (name, minClose, seconds) in [('ilham', 52, 192.0), ('sarging', 57, 189.0)]) {
    test('AI sync matches Suno timing: $name', () {
      final heard = [
        for (final w in jsonDecode(File('test/fixtures/heard_$name.json').readAsStringSync()) as List)
          HeardWord((w as List)[0] as String, (w[1] as num).toDouble()),
      ];
      final lyricsFile = name == 'ilham' ? 'suno_lyrics.txt' : '${name}_lyrics.txt';
      final srtFile = name == 'ilham' ? 'suno_subs.srt' : '${name}_subs.srt';
      final lines = lyricLinesFrom(File('test/fixtures/$lyricsFile').readAsStringSync());
      final truth = linesFromSrt(parseSrt(File('test/fixtures/$srtFile').readAsStringSync()), songSeconds: seconds);
      final r = alignLyrics(lines, heard);
      final errs = [for (var i = 0; i < lines.length; i++) (r.starts[i] - truth[i].start).abs()];
      final worst = [for (var i = 0; i < lines.length; i++) if (errs[i] > 0.5) '${i + 1}:${errs[i].toStringAsFixed(1)}s'];
      final sorted = [...errs]..sort();
      final close = errs.where((e) => e <= 0.5).length;
      // ignore: avoid_print
      print('$name within 0.5s: $close/${lines.length}, median ${sorted[sorted.length ~/ 2].toStringAsFixed(2)}s, off: $worst');
      expect(close, greaterThanOrEqualTo(minClose));
      expect(sorted[sorted.length ~/ 2], lessThan(0.2));
    });
  }

  test('long words heard as several words still match', () {
    expect(soundsLikeSplit('alhamdulillah', 'illhumbleit'), isTrue);
    expect(soundsLikeSplit('borrowed', 'theywere'), isFalse);
    expect(soundsLikeSplit('love', 'lovely'), isFalse); // short words never split
  });
}
