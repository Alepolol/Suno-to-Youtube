import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/lyric_align.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';
import 'package:suno_to_youtube/utils/srt.dart';

/// Scores AI sync against Suno's own exact timing for "Ilham 3AM" (the
/// answer key comes from the song's .m4a). Guards against changes that
/// quietly make sync worse.
void main() {
  test('AI sync matches Suno timing on a real song', () {
    final heard = [
      for (final w in jsonDecode(File('test/fixtures/heard_ilham.json').readAsStringSync()) as List)
        HeardWord((w as List)[0] as String, (w[1] as num).toDouble()),
    ];
    final lines = lyricLinesFrom(File('test/fixtures/suno_lyrics.txt').readAsStringSync());
    final truth = linesFromSrt(parseSrt(File('test/fixtures/suno_subs.srt').readAsStringSync()), songSeconds: 192);
    final r = alignLyrics(lines, heard);
    final errs = [for (var i = 0; i < lines.length; i++) (r.starts[i] - truth[i].start).abs()]..sort();
    final close = errs.where((e) => e <= 0.5).length;
    // ignore: avoid_print
    print('within 0.5s: $close/${lines.length}, median ${errs[errs.length ~/ 2].toStringAsFixed(2)}s');
    expect(close, greaterThanOrEqualTo(46));
    expect(errs[errs.length ~/ 2], lessThan(0.3));
  });

  test('long words heard as several words still match', () {
    expect(soundsLikeSplit('alhamdulillah', 'illhumbleit'), isTrue);
    expect(soundsLikeSplit('borrowed', 'theywere'), isFalse);
    expect(soundsLikeSplit('love', 'lovely'), isFalse); // short words never split
  });
}
