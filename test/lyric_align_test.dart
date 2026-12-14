import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/lyric_align.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';

// Fixtures: what Whisper tiny heard from Alif's two real Suno songs.
List<HeardWord> heard(String f) => [
      for (final w in jsonDecode(File('test/fixtures/$f').readAsStringSync()) as List)
        HeardWord(w[0] as String, (w[1] as num).toDouble()),
    ];

void main() {
  test('English song: nearly every line auto-timed', () {
    final lines = lyricLinesFrom(File('test/fixtures/lyrics_en.txt').readAsStringSync());
    final r = alignLyrics(lines, heard('heard_en.json'));
    expect(lines.length, 61);
    expect(r.matchedLines, greaterThanOrEqualTo(59));
    expect(r.starts.first, closeTo(11.92, 0.3)); // "We had big plans..."
    expect(guessLanguage(lines), 'en');
    for (var i = 1; i < r.starts.length; i++) {
      expect(r.starts[i], greaterThan(r.starts[i - 1]));
    }
  });

  test('Malay song: nearly every line auto-timed', () {
    final lines = lyricLinesFrom(File('test/fixtures/lyrics_ms.txt').readAsStringSync());
    final r = alignLyrics(lines, heard('heard_ms.json'));
    expect(lines.first, 'Bismillah...'); // "(perlahan)" note removed
    expect(lines.contains('Alhamdulillah'), isFalse); // "(Alhamdulillah)" removed
    expect(r.matchedLines, greaterThanOrEqualTo(lines.length - 3));
    expect(r.starts[1], closeTo(21.15, 0.3)); // "Kau kenal aku..."
    expect(guessLanguage(lines), 'ms');
  });

  test('garbage hearing gives low quality (so the app offers tap mode)', () {
    final lines = ['We had big plans on a borrowed table', 'Receipts and notebooks'];
    final r = alignLyrics(lines, [for (var i = 0; i < 20; i++) HeardWord('memang', i.toDouble())]);
    expect(r.quality, lessThan(0.5));
  });
}
