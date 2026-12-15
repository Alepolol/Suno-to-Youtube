import '../models/lyric_line.dart';
import 'lyric_text.dart';

/// One subtitle entry: text shown from [start] to [end] (seconds).
class SrtCue {
  const SrtCue(this.start, this.end, this.text);
  final double start;
  final double end;
  final String text;
}

/// Reads subtitle text in the common .srt format:
///   1
///   00:00:09,459 --> 00:00:14,553
///   Three in the morning, phone light on my face
List<SrtCue> parseSrt(String srt) {
  final time = RegExp(r'(\d+):(\d+):(\d+)[,.](\d+)\s*-->\s*(\d+):(\d+):(\d+)[,.](\d+)');
  double secs(Match m, int i) =>
      int.parse(m[i]!) * 3600 + int.parse(m[i + 1]!) * 60 + int.parse(m[i + 2]!) + int.parse(m[i + 3]!.padRight(3, '0').substring(0, 3)) / 1000;
  final cues = <SrtCue>[];
  for (final block in srt.replaceAll('\r', '').split(RegExp(r'\n\s*\n'))) {
    final lines = block.trim().split('\n');
    final i = lines.indexWhere(time.hasMatch);
    if (i < 0) continue;
    final m = time.firstMatch(lines[i])!;
    cues.add(SrtCue(secs(m, 1), secs(m, 5), lines.sublist(i + 1).join(' ').trim()));
  }
  return cues;
}

/// Turns Suno's timed lyrics into on-screen lyric lines. Section tags like
/// [Verse 1] and notes like (soft keys) are dropped, the same way pasted
/// lyrics are cleaned.
List<LyricLine> linesFromSrt(List<SrtCue> cues, {required double songSeconds}) {
  final texts = <String>[];
  final starts = <double>[];
  for (final c in cues) {
    final cleaned = lyricLinesFrom(c.text);
    if (cleaned.isEmpty) continue;
    texts.add(cleaned.join(' '));
    starts.add(c.start);
  }
  return timeLines(texts, starts, lastEnd: songSeconds);
}
