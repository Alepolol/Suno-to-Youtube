import '../../utils/file_names.dart';

/// A lyric line already drawn as a transparent picture, with its timing.
class LyricOverlay {
  const LyricOverlay({required this.imagePath, required this.start, required this.end});
  final String imagePath;
  final double start;
  final double end;
}

/// Builds the FFmpeg command for step 2 of the render: takes the
/// already-framed picture(s) and the song, adds the waveform and lyrics,
/// and writes the final MP4.
///
/// Pure text-building, no phone features, so it can be tested on a computer.
List<String> buildMainCommand({
  required List<String> framedImages,
  required int width,
  required int height,
  required String audioPath,
  required double? seconds,
  required int fps,
  required bool waveform,
  required List<LyricOverlay> lyrics,
  required String outPath,
  double crossfade = 1.0,
}) {
  final args = <String>['-y'];
  final n = framedImages.length;
  final total = seconds ?? 0;

  // --- Inputs ------------------------------------------------------------
  // Pictures first (inputs 0..n-1).
  if (n == 1) {
    args.addAll(['-loop', '1', '-framerate', '$fps', '-i', framedImages[0]]);
  } else {
    // Slideshow: each photo shows for an equal share of the song, plus
    // a little extra that overlaps with the next photo for the crossfade.
    final share = total > 0 ? total / n : 10.0;
    for (final img in framedImages) {
      final len = (share + crossfade).toStringAsFixed(3);
      args.addAll(['-loop', '1', '-framerate', '$fps', '-t', len, '-i', img]);
    }
  }
  final audioIndex = n;
  args.addAll(['-i', audioPath]);
  // Lyric pictures after the song (single still images).
  for (final l in lyrics) {
    args.addAll(['-i', l.imagePath]);
  }

  // --- Filter recipe -------------------------------------------------------
  final f = <String>[];
  var current = '[0:v]';

  if (n > 1) {
    final share = total > 0 ? total / n : 10.0;
    var prev = '[0:v]';
    for (var k = 1; k < n; k++) {
      final out = '[x$k]';
      final offset = (k * share).toStringAsFixed(3);
      f.add('$prev[$k:v]xfade=transition=fade:duration=$crossfade:offset=$offset$out');
      prev = out;
    }
    current = prev;
  }

  if (waveform) {
    final waveH = (height * 0.18).round();
    final y = (height * 0.05).round();
    f.add('[$audioIndex:a]aformat=channel_layouts=mono,'
        'showwaves=s=${width}x$waveH:mode=cline:rate=$fps:scale=sqrt:draw=full:colors=0xFFFFFF[wave]');
    f.add('$current[wave]overlay=0:H-h-$y:shortest=1[w0]');
    current = '[w0]';
  }

  for (var i = 0; i < lyrics.length; i++) {
    final l = lyrics[i];
    final input = audioIndex + 1 + i;
    final out = '[l$i]';
    f.add("$current[$input:v]overlay=0:0:"
        "enable='between(t,${l.start.toStringAsFixed(2)},${l.end.toStringAsFixed(2)})'$out");
    current = out;
  }

  f.add('${current}format=yuv420p[v]');

  args.addAll(['-filter_complex', f.join(';')]);
  args.addAll(['-map', '[v]', '-map', '$audioIndex:a']);

  // --- Encoding ------------------------------------------------------------
  final moving = waveform || n > 1;
  args.addAll([
    '-c:v', 'libx264', '-preset', 'veryfast',
    // "stillimage" tuning only helps when the picture doesn't move.
    if (!moving) ...['-tune', 'stillimage'],
    '-crf', moving ? '22' : '20',
    '-r', '$fps',
    ...audioArgs(audioPath),
    // Stop exactly when the song ends.
    if (seconds != null) ...['-t', seconds.toStringAsFixed(3)] else '-shortest',
    '-movflags', '+faststart',
    outPath,
  ]);
  return args;
}

/// MP3/M4A/AAC go in untouched (no quality loss).
/// Anything else (like WAV) is converted to high-quality AAC.
List<String> audioArgs(String audioPath) {
  const copyable = {'mp3', 'm4a', 'aac'};
  if (copyable.contains(extensionOf(audioPath))) return ['-c:a', 'copy'];
  return ['-c:a', 'aac', '-b:a', '320k'];
}
