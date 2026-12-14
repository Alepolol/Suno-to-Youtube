import '../models/lyric_line.dart';

/// Turns pasted lyrics into the lines that will show on screen.
/// Removes Suno section tags like [Verse 1], performance notes in
/// brackets like (perlahan) or (Alhamdulillah), and empty lines.
List<String> lyricLinesFrom(String pasted) {
  final brackets = RegExp(r'\[[^\]]*\]|\([^)]*\)');
  return pasted
      .split('\n')
      .map((l) => l.replaceAll(brackets, '').replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((l) => l.isNotEmpty)
      .toList();
}

/// Builds timed lines from the moments the user tapped.
///
/// Each line shows from its tap until the next line's tap, but never for
/// more than [maxShow] seconds, so a line doesn't hang on screen through a
/// long instrumental. The last line ends at [lastEnd].
///
/// [wordOffsets] (optional) gives, per line, when each word is sung in
/// seconds after the line's start; it is kept on the line for word-by-word
/// animations.
List<LyricLine> timeLines(
  List<String> lines,
  List<double> starts, {
  required double lastEnd,
  double maxShow = 10,
  List<List<double?>?>? wordOffsets,
}) {
  final out = <LyricLine>[];
  for (var i = 0; i < starts.length && i < lines.length; i++) {
    final start = starts[i];
    final next = i + 1 < starts.length ? starts[i + 1] : lastEnd;
    final end = next - start > maxShow ? start + maxShow : next;
    final words = wordOffsets != null && i < wordOffsets.length ? wordOffsets[i] : null;
    if (end > start) out.add(LyricLine(text: lines[i], start: start, end: end, words: words));
  }
  return out;
}
