import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min_gpl/ffprobe_kit.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/lyric_line.dart';
import '../../utils/srt.dart';
import '../render/ffmpeg_runner.dart';

/// Lyrics that Suno already put inside the song file.
class EmbeddedLyrics {
  const EmbeddedLyrics({required this.text, this.timed});

  /// The lyrics as Suno wrote them (with [Verse] tags), ready to paste.
  final String text;

  /// Suno's own line timings (newer .m4a downloads). Null if the file only
  /// has the text (e.g. .mp3 downloads).
  final List<LyricLine>? timed;
}

/// Looks inside a song file for Suno's lyrics. Newer Suno .m4a files carry
/// both the lyrics and their timings (as a subtitle track); .mp3 files carry
/// just the lyrics text. Returns null if there's nothing.
Future<EmbeddedLyrics?> readEmbeddedLyrics(String audioPath) async {
  try {
    final info = (await FFprobeKit.getMediaInformation(audioPath)).getMediaInformation();
    if (info == null) return null;

    // Lyrics text: a tag named "lyrics", "LYRICS", "lyrics-eng"...
    String? text;
    (info.getTags() ?? const {}).forEach((k, v) {
      if (text == null && '$k'.toLowerCase().startsWith('lyrics') && v is String && v.trim().isNotEmpty) {
        text = v.replaceAll(r'\n', '\n').trim();
      }
    });

    // Timings: a subtitle track.
    List<LyricLine>? timed;
    final hasSubs = info.getStreams().any((s) => s.getType() == 'subtitle');
    if (hasSubs) {
      final tmp = await getTemporaryDirectory();
      final srt = File('${tmp.path}/suno_lyrics.srt');
      try {
        await FfmpegRunner().run(['-y', '-i', audioPath, '-map', '0:s:0', '-f', 'srt', srt.path]);
        final cues = parseSrt(await srt.readAsString());
        final seconds = double.tryParse(info.getDuration() ?? '') ?? (cues.isEmpty ? 0 : cues.last.end + 5);
        final lines = linesFromSrt(cues, songSeconds: seconds);
        if (lines.length >= 3) timed = lines;
        // Old files may have timings but no lyrics tag: rebuild the text.
        text ??= cues.map((c) => c.text).join('\n');
      } finally {
        if (await srt.exists()) await srt.delete();
      }
    }
    final t = text;
    if (t == null || t.isEmpty) return null;
    return EmbeddedLyrics(text: t, timed: timed);
  } catch (_) {
    return null; // never let this break picking a song
  }
}
