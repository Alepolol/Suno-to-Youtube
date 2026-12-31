import 'dart:math' as math;
import '../../models/style/beat_style.dart';
import '../../models/style/text_position.dart';
import '../../models/style/wave_style.dart';
import '../../utils/file_names.dart';
import 'beat_commands.dart';
import 'video_encoder.dart';
import 'wave_filter.dart';

/// A lyric line already drawn as a transparent picture, with its timing.
class LyricOverlay {
  const LyricOverlay({required this.imagePath, required this.start, required this.end});
  final String imagePath;
  final double start;
  final double end;
}

/// Space around the text inside the strip, as a share of frame height,
/// so letter tails, glow and motion are never cut off.
const lyricMargin = 0.025;

/// The strip of the frame where lyrics sit: (top edge, strip height).
/// Lyric pictures are only this strip, not the whole frame, so FFmpeg
/// blends far fewer pixels per frame. Shared by the painter and the command
/// so both always agree on where the strip is.
({int top, int height}) lyricBand(
  int frameHeight, {
  required bool aboveWaveform,
  TextPosition position = TextPosition.bottom,
  double? lyricY,
}) {
  var h = (frameHeight * 0.26).round();
  if (h.isOdd) h += 1;
  final double top;
  // Dragged by the user: centre the lyrics exactly there.
  if (lyricY != null) {
    top = frameHeight * lyricY - h / 2;
    return (top: top.round().clamp(0, frameHeight - h), height: h);
  }
  switch (position) {
    case TextPosition.top:
      top = frameHeight * 0.05;
    case TextPosition.middle:
      top = (frameHeight - h) / 2;
    case TextPosition.bottom:
      // Text ends at 74% (88% without a wave).
      top = frameHeight * ((aboveWaveform ? 0.74 : 0.88) + lyricMargin) - h;
  }
  return (top: top.round().clamp(0, frameHeight - h), height: h);
}

/// Writes the lyric "playlist": which lyric picture shows when, with a
/// blank (see-through) picture in the gaps. FFmpeg plays it as ONE layer,
/// which is much lighter than stacking every line as its own layer.
String buildLyricPlaylist(List<LyricOverlay> lyrics, {required String blankPath, required double songSeconds}) {
  final b = StringBuffer();
  var t = 0.0;
  void add(String path, double secs) {
    if (secs < 0.01) return;
    b
      ..writeln("file '${path.replaceAll("'", "'\\''")}'")
      ..writeln('duration ${secs.toStringAsFixed(3)}');
  }

  for (final l in lyrics) {
    if (l.start > t) add(blankPath, l.start - t);
    final start = l.start < t ? t : l.start;
    add(l.imagePath, l.end - start);
    if (l.end > t) t = l.end;
  }
  add(blankPath, (songSeconds - t).clamp(0.1, double.infinity));
  // The last entry is listed twice so its duration is respected.
  b.writeln("file '${blankPath.replaceAll("'", "'\\''")}'");
  return b.toString();
}

/// Builds the FFmpeg command for step 2 of the render: takes the
/// already-framed picture(s) and the song, adds the waveform and lyrics,
/// and writes the final MP4.
///
/// Pure text-building, no phone features, so it can be tested on a computer.
/// How long the title card shows at the start (fade in + hold + fade out).
const titleCardSeconds = 4.0;

List<String> buildMainCommand({
  required List<String> framedImages,
  required int width,
  required int height,
  required String audioPath,
  double audioStart = 0,
  required double? seconds,
  required int fps,
  required bool waveform,
  WaveStyle waveStyle = WaveStyle.classic,
  int waveStart = 0xFFFFFF,
  int waveEnd = 0xFFFFFF,
  String? lyricPlaylistPath,
  int lyricTop = 0,
  bool zoom = false,
  BeatStyle? beat,
  String? beatCommandsPath,
  String? titleCardPath,
  required String outPath,
  double crossfade = 1.0,
  String? backgroundVideo,
  String? videoFrameFilter,
  String? shadeMaskPath,
  bool backgroundIsPlaylist = false,
  bool fadeEdges = false,
  VideoEncoder encoder = VideoEncoder.phone,
}) {
  final args = <String>['-y'];
  // A background video (Pro) takes the place of the picture(s).
  final video = backgroundVideo != null;
  final n = video ? 1 : framedImages.length;
  final total = seconds ?? 0;

  // --- Inputs ------------------------------------------------------------
  // Pictures first (inputs 0..n-1). Each is read and decoded ONCE, then
  // repeated in memory (see [_still]). Letting FFmpeg loop the file instead
  // re-decodes the PNG for every frame, which made renders ~3x slower.
  if (video) {
    // Loops forever if shorter than the song; the video length (-t /
    // -shortest) ends it. Its own sound is ignored (only the song is used).
    // Several clips: [backgroundVideo] is a list of prepared clips, already
    // repeated to cover the whole song.
    args.addAll(backgroundIsPlaylist
        ? ['-f', 'concat', '-safe', '0', '-i', backgroundVideo]
        : ['-stream_loop', '-1', '-i', backgroundVideo]);
  } else {
    for (final img in framedImages) {
      args.addAll(['-i', img]);
    }
  }
  final audioIndex = n;
  if (audioStart > 0) args.addAll(['-ss', audioStart.toStringAsFixed(3)]);
  args.addAll(['-i', audioPath]);
  // Lyrics as one playlist stream, right after the song.
  if (lyricPlaylistPath != null) {
    args.addAll(['-f', 'concat', '-safe', '0', '-i', lyricPlaylistPath]);
  }
  // Title card: shown for the first few seconds only.
  final titleIndex = audioIndex + (lyricPlaylistPath != null ? 2 : 1);
  if (titleCardPath != null) {
    args.addAll(['-i', titleCardPath]);
  }
  // Shade layer for a video background (made once, see shadeMaskFilter).
  final maskIndex = titleIndex + (titleCardPath != null ? 1 : 0);
  if (video && shadeMaskPath != null) {
    args.addAll(['-i', shadeMaskPath]);
  }

  // --- Filter recipe -------------------------------------------------------
  final f = <String>[];
  var current = '[p0]';

  if (video) {
    f.add(videoFrameFilter!);
    if (shadeMaskPath != null) {
      f.add('[p0][$maskIndex:v]overlay=0:0[s0]');
      current = '[s0]';
    }
  } else if (n == 1) {
    // Forever; the video length (-t / -shortest) ends it.
    f.add(_still(0, fps, null));
  } else {
    // Slideshow: each photo shows for an equal share of the song, plus
    // a little extra that overlaps with the next photo for the crossfade.
    final share = total > 0 ? total / n : 10.0;
    for (var k = 0; k < n; k++) {
      f.add(_still(k, fps, share + crossfade));
    }
    var prev = '[p0]';
    for (var k = 1; k < n; k++) {
      final out = '[x$k]';
      final offset = (k * share).toStringAsFixed(3);
      f.add('$prev[p$k]xfade=transition=fade:duration=$crossfade:offset=$offset$out');
      prev = out;
    }
    current = prev;
  }

  if (beat != null && beatCommandsPath != null) {
    // Moves with the beat (see beat_commands.dart). The slow zoom, if on,
    // is folded into the same filters so the picture is only scaled once.
    f.add(beatFilter(
      input: current,
      output: '[b0]',
      commandsPath: beatCommandsPath,
      width: width,
      height: height,
      style: beat,
      zoom: zoom,
    ));
    current = '[b0]';
  } else if (zoom) {
    // Moving picture: the picture slowly zooms in and out ("breathing",
    // 0% to 10% bigger, one cycle every 16 seconds). Re-scaling every frame
    // and cropping back to size is cheap and steady; the smoother
    // zoompan method was 3x slower in testing.
    f.add("${current}scale=w='$width*(1.05+0.05*sin(2*PI*t/16))':h=-1:eval=frame:flags=bicubic,"
        'crop=$width:$height,setsar=1[z0]');
    current = '[z0]';
  }

  if (waveform) {
    final waveH = (height * 0.18).round();
    final y = (height * 0.05).round();
    f.add(buildWaveFilter(
      style: waveStyle,
      audio: '[$audioIndex:a]',
      width: width,
      height: waveH.isOdd ? waveH + 1 : waveH,
      fps: fps,
      startColor: waveStart,
      endColor: waveEnd,
    ));
    f.add('$current[wave]overlay=0:H-h-$y:shortest=1[w0]');
    current = '[w0]';
  }

  if (titleCardPath != null) {
    // Fades in, stays, fades out. After that it simply stops showing.
    final out = (titleCardSeconds - 0.6).toStringAsFixed(1);
    f.add('[$titleIndex:v]format=rgba,loop=loop=${(titleCardSeconds * fps).round() - 1}:size=1,'
        'setpts=N/$fps/TB,fade=t=in:st=0.3:d=0.6:alpha=1,fade=t=out:st=$out:d=0.6:alpha=1[tc]');
    f.add('$current[tc]overlay=0:0:eof_action=pass[t0]');
    current = '[t0]';
  }

  if (lyricPlaylistPath != null) {
    f.add('[${audioIndex + 1}:v]fps=$fps,format=rgba[ly]');
    f.add('$current[ly]overlay=0:$lyricTop:eof_action=pass[l0]');
    current = '[l0]';
  }

  f.add('${current}format=${encoder.pixelFormat}[v]');

  args.addAll(['-filter_complex', f.join(';')]);
  args.addAll(['-map', '[v]', '-map', '$audioIndex:a']);

  // --- Encoding ------------------------------------------------------------
  final moving = waveform || n > 1 || zoom || video || beat != null;
  args.addAll([
    ...encoder.args(
      bitrate: videoBitrate(width: width, height: height, moving: moving, film: video),
      fps: fps,
    ),
    '-r', '$fps',
    // Shorts: a soft start and a 2 second fade at the end, since the clip
    // cuts into the middle of the song (needs re-encoding the sound).
    if (fadeEdges && seconds != null) ...[
      '-af', 'afade=t=in:d=0.5,afade=t=out:st=${(seconds - 2).clamp(0, seconds).toStringAsFixed(2)}:d=2',
      '-c:a', 'aac', '-b:a', '256k',
    ] else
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

/// Input [k] (one still picture) as a video stream [p<k>]: decoded once,
/// then the frame is repeated [seconds] long (forever if null) at [fps].
String _still(int k, int fps, double? seconds) {
  final loops = seconds == null ? -1 : math.max(0, (seconds * fps).round() - 1);
  return '[$k:v]loop=loop=$loops:size=1,setpts=N/$fps/TB,setsar=1[p$k]';
}

/// Lists prepared clips (path, seconds) in order, starting over from the
/// first one as many times as needed to last the whole song.
/// Unknown song length: plays the set 20 times (the song still ends it).
String buildClipPlaylist(List<(String, double)> clips, {required double? songSeconds}) {
  final b = StringBuffer();
  final target = songSeconds ?? double.infinity;
  final perRound = clips.fold(0.0, (a, c) => a + c.$2);
  var total = 0.0;
  var rounds = 0;
  while (total < target + 1 && rounds < (songSeconds == null ? 20 : 10000)) {
    for (final c in clips) {
      b.writeln("file '${c.$1.replaceAll("'", "'\\''")}'");
      total += c.$2;
    }
    rounds++;
    if (perRound <= 0) break;
  }
  return b.toString();
}
