import '../models/lyric_line.dart';

/// Turns pasted lyrics into the lines that will show on screen.
/// Removes Suno section tags like [Verse 1] or [Chorus] and empty lines.
List<String> lyricLinesFrom(String pasted) {
  final tag = RegExp(r'^\s*[\[(].*[\])]\s*$'); // a whole line in [ ] or ( )
  return pasted
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty && !tag.hasMatch(l))
      .toList();
}

/// Builds timed lines from the moments the user tapped.
///
/// Each line shows from its tap until the next line's tap, but never for
/// more than [maxShow] seconds, so a line doesn't hang on screen through a
/// long instrumental. The last line ends at [lastEnd].
List<LyricLine> timeLines(
  List<String> lines,
  List<double> starts, {
  required double lastEnd,
  double maxShow = 10,
}) {
  final out = <LyricLine>[];
  for (var i = 0; i < starts.length && i < lines.length; i++) {
    final start = starts[i];
    final next = i + 1 < starts.length ? starts[i + 1] : lastEnd;
    final end = next - start > maxShow ? start + maxShow : next;
    if (end > start) out.add(LyricLine(text: lines[i], start: start, end: end));
  }
  return out;
}
