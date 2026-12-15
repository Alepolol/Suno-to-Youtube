import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/lyric_line.dart';
import 'package:suno_to_youtube/utils/shorts_window.dart';

void main() {
  final lines = [
    for (var i = 0; i < 20; i++) LyricLine(text: 'line $i', start: 10.0 + i * 8, end: 17.0 + i * 8, words: [0, 1.5]),
  ];

  test('finds the first chorus line', () {
    const text = '[Intro]\n(hmm)\n[Verse]\na\nb\n\n[Pre-Chorus]\nc\n[Chorus]\nd\ne\n[Chorus]\nf';
    expect(chorusLineIndex(text), 3); // a b c, then d
    expect(chorusLineIndex('a\nb'), isNull);
  });

  test('starts just before the chorus and lasts 45s', () {
    final w = pickShortsWindow(lyricsText: '[Verse]\na\nb\nc\n[Chorus]\nd', lines: lines, songSeconds: 200);
    expect(w.start, closeTo(10 + 3 * 8 - 1, 0.001));
    expect(w.length, shortsSeconds);
  });

  test('no chorus: line nearest 30%; never runs past the end', () {
    final w = pickShortsWindow(lyricsText: '', lines: lines, songSeconds: 200);
    expect(w.start, closeTo(57, 0.001)); // line at 58 is nearest 60
    final late = pickShortsWindow(lyricsText: '', lines: const [], songSeconds: 50);
    expect(late.start + late.length, lessThanOrEqualTo(50));
    final tiny = pickShortsWindow(lyricsText: '', lines: const [], songSeconds: 30);
    expect((tiny.start, tiny.length), (0.0, 30.0));
  });

  test('lines inside the clip move to start at 0, words move with them', () {
    final out = linesForShorts(lines, 33, 45);
    // line 2 (26-33) ends exactly at the start, so it's left out;
    // line 3 starts at 34 -> 1.0 in the clip, its words unchanged.
    expect(out.first.text, 'line 3');
    expect(out.first.start, closeTo(1, 0.001));
    expect(out.first.words, [0, 1.5]);
    // A line already playing when the clip starts: its words shift back.
    final mid = linesForShorts(lines, 36, 45).first;
    expect((mid.text, mid.start), ('line 3', 0.0));
    expect(mid.words, [-2, -0.5]);
    expect(out.last.end, lessThanOrEqualTo(45));
  });
}
