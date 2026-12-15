import '../models/lyric_line.dart';

/// Longest Shorts clip we make (YouTube allows up to 3 minutes, but the
/// chorus plus a bit is what works on Shorts).
const shortsSeconds = 45.0;

/// Which part of the song goes in the Shorts version: (start, length).
///
/// 1. The first [Chorus] in the lyrics, starting a moment before it's sung.
/// 2. No chorus tag: the lyric line nearest 30% into the song.
/// 3. No timed lyrics: 30% into the song.
/// Always ends before the song does, and is never shorter than it must be.
({double start, double length}) pickShortsWindow({
  required String lyricsText,
  required List<LyricLine> lines,
  required double? songSeconds,
}) {
  final song = songSeconds ?? 0;
  double start;
  final chorus = chorusLineIndex(lyricsText);
  if (chorus != null && chorus < lines.length) {
    start = lines[chorus].start - 1.0;
  } else if (lines.isNotEmpty && song > 0) {
    final target = song * 0.3;
    start = lines.reduce((a, b) => (a.start - target).abs() <= (b.start - target).abs() ? a : b).start - 1.0;
  } else {
    start = song * 0.3;
  }
  if (song <= 0) return (start: start < 0 ? 0 : start, length: shortsSeconds);
  if (song <= shortsSeconds) return (start: 0, length: song);
  // Keep the whole clip inside the song.
  if (start + shortsSeconds > song) start = song - shortsSeconds;
  if (start < 0) start = 0;
  return (start: start, length: shortsSeconds);
}

/// Which on-screen lyric line the first [Chorus] starts at, counting lines
/// the same way the lyrics screen does (tags, notes and blank lines don't
/// count). Null if there's no chorus tag.
int? chorusLineIndex(String lyricsText) {
  final brackets = RegExp(r'\[[^\]]*\]|\([^)]*\)');
  var count = 0;
  var inChorus = false;
  for (final line in lyricsText.split('\n')) {
    if (RegExp(r'\[\s*(pre-?)?chorus', caseSensitive: false).hasMatch(line) &&
        !RegExp(r'pre-?chorus', caseSensitive: false).hasMatch(line)) {
      inChorus = true;
    }
    final clean = line.replaceAll(brackets, '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) continue;
    if (inChorus) return count;
    count++;
  }
  return null;
}

/// The lyric lines that fall inside the clip, moved so the clip starts at 0.
List<LyricLine> linesForShorts(List<LyricLine> lines, double start, double length) {
  final end = start + length;
  final out = <LyricLine>[];
  for (final l in lines) {
    if (l.end <= start || l.start >= end) continue;
    final s = (l.start - start).clamp(0.0, length);
    final e = (l.end - start).clamp(0.0, length);
    if (e - s < 0.3) continue;
    // Word timings are measured from the line start, so they move with it.
    final shift = s - (l.start - start);
    final words = l.words?.map((w) => w == null ? null : w - shift).toList();
    out.add(LyricLine(text: l.text, start: s, end: e, words: words));
  }
  return out;
}
