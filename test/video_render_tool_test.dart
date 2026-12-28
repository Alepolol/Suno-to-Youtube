// Dev tool: renders video backgrounds with the app's own recipes, using the
// computer's FFmpeg. Runs only with RENDER_OUT set (a folder with c1.mp4,
// c2.mp4, c3_hdr.mp4, still.png and song.mp3). Writes timings to times.txt.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/models/style/lyric_font.dart';
import 'package:suno_to_youtube/models/style/presets.dart';
import 'package:suno_to_youtube/services/render/frame_filter.dart';
import 'package:suno_to_youtube/services/render/hdr_lut.dart';
import 'package:suno_to_youtube/services/render/lyric_painter.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';
import 'package:suno_to_youtube/services/render/title_card_painter.dart';
import 'package:suno_to_youtube/services/render/video_background.dart';
import 'package:suno_to_youtube/services/render/video_encoder.dart';
import 'package:suno_to_youtube/services/render/video_frame_filter.dart';
import 'package:suno_to_youtube/utils/lyric_align.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';
import 'package:suno_to_youtube/utils/shorts_window.dart';

void main() {
  final out = Platform.environment['RENDER_OUT'];
  test('video background render', () async {
    final times = StringBuffer();
    Future<void> ff(String label, List<String> args) async {
      final sw = Stopwatch()..start();
      final r = await Process.run('ffmpeg', ['-loglevel', 'error', ...args]);
      if (r.exitCode != 0) throw 'ffmpeg failed ($label): ${r.stderr}';
      times.writeln('$label: ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}s');
    }

    Future<double> dur(String p) async {
      final r = await Process.run('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', p]);
      return double.parse((r.stdout as String).trim());
    }

    for (final f in LyricFont.values) {
      final name = Directory('assets/fonts').listSync().map((e) => e.path).firstWhere((n) => n.contains('/${f.family}') && n.endsWith('.ttf'));
      await (FontLoader(f.family)..addFont(Future.value(ByteData.sublistView(File(name).readAsBytesSync())))).load();
    }
    final heard = [
      for (final w in jsonDecode(File('test/fixtures/heard_en.json').readAsStringSync()) as List)
        HeardWord((w as List)[0] as String, (w[1] as num).toDouble()),
    ];
    final texts = lyricLinesFrom(File('test/fixtures/lyrics_en.txt').readAsStringSync());
    final r = alignLyrics(texts, heard);
    final offsets = [
      for (var i = 0; i < texts.length; i++) [for (final t in r.wordTimes[i]) t == null ? null : t - r.starts[i]],
    ];
    final all = timeLines(texts, r.starts, lastEnd: 221, wordOffsets: offsets);
    final lines = all.where((l) => l.start < 30).toList();

    const w = 1080, h = 1920, fps = 30, secs = 30.0;
    final style = StylePreset.all.firstWhere((p) => p.name == 'Kinetic').style;
    final ov = await LyricPainter.paintAll(lines, style: style, width: w, height: h, folder: out!, fps: fps, aboveWaveform: true);
    final blank = await LyricPainter.paintBlank(style: style, width: w, height: h, folder: out, aboveWaveform: true);
    File('$out/lyrics.txt').writeAsStringSync(buildLyricPlaylist(ov, blankPath: blank, songSeconds: secs));
    final title = await TitleCardPainter.paint(title: 'Thank You Awak - Optimist B', style: style, width: w, height: h, folder: out);
    const shade = Shade(bottom: true);
    await ff('shade layer', ['-y', '-i', '$out/still.png', '-filter_complex', shadeMaskFilter(shade), '-map', '[v]', '-frames:v', '1', '$out/shade.png']);

    List<String> main(String bg, String filter, bool playlist, String o) => buildMainCommand(encoder: VideoEncoder.basic,
          framedImages: const [], width: w, height: h, audioPath: '$out/song.mp3', seconds: secs, fps: fps,
          waveform: true, waveStyle: style.wave, waveStart: style.theme.waveStart, waveEnd: style.theme.waveEnd,
          lyricPlaylistPath: '$out/lyrics.txt', lyricTop: lyricBand(h, aboveWaveform: true, position: style.position).top,
          titleCardPath: title, outPath: o,
          backgroundVideo: bg, videoFrameFilter: filter, shadeMaskPath: '$out/shade.png', backgroundIsPlaylist: playlist);

    // A: one clip, blurred fill (portrait clip in a portrait frame).
    await ff('A one clip (render)', main('$out/c1.mp4',
        buildVideoFrameFilter(width: w, height: h, fit: FitStyle.blur, fps: fps), false, '$out/A_one_clip.mp4'));

    // B: three clips (portrait, landscape, HDR), blurred fill.
    File('$out/hdr_pq.cube').writeAsStringSync(buildHdrCube(HdrKind.pq));
    final clips = <(String, double)>[];
    for (final (i, c) in ['c1.mp4', 'c2.mp4', 'c3_hdr.mp4'].indexed) {
      final fix = c.contains('hdr') ? hdrFixFilter('$out/hdr_pq.cube') : '';
      final o = '$out/prep_$i.mp4';
      await ff('B prepare $c', ['-y', '-i', '$out/$c', '-filter_complex',
        buildVideoFrameFilter(width: w, height: h, fit: FitStyle.blur, fps: fps, colourFix: fix, output: '[v]', toYuv: true),
        '-map', '[v]', '-an', ...draftClipArgs, o]);
      clips.add((o, await dur(o)));
    }
    File('$out/clips.txt').writeAsStringSync(buildClipPlaylist(clips, songSeconds: secs));
    await ff('B three clips (render)', main('$out/clips.txt', '[0:v]fps=$fps,setsar=1[p0]', true, '$out/B_three_clips.mp4'));
    // C: Shorts version from a picture: 20s starting 40s into the song.
    if (Platform.environment['SHORTS'] != null) {
      final sl = linesForShorts(all, 40, 20);
      final sdir = Directory('$out/shorts')..createSync(recursive: true);
      final sov = await LyricPainter.paintAll(sl, style: style, width: w, height: h, folder: sdir.path, fps: 20, aboveWaveform: true);
      final sblank = await LyricPainter.paintBlank(style: style, width: w, height: h, folder: sdir.path, aboveWaveform: true);
      File('${sdir.path}/lyrics.txt').writeAsStringSync(buildLyricPlaylist(sov, blankPath: sblank, songSeconds: 20));
      File('$out/shorts_lines.json').writeAsStringSync(jsonEncode([for (final l in sl) [l.text, l.start, l.end]]));
      await ff('C shorts (render)', buildMainCommand(encoder: VideoEncoder.basic,
          framedImages: ['$out/still.png'], width: w, height: h, audioPath: '$out/song.mp3', audioStart: 40, seconds: 20, fps: 20,
          waveform: true, waveStyle: style.wave, waveStart: style.theme.waveStart, waveEnd: style.theme.waveEnd,
          lyricPlaylistPath: '${sdir.path}/lyrics.txt', lyricTop: lyricBand(h, aboveWaveform: true, position: style.position).top,
          titleCardPath: title, fadeEdges: true, outPath: '$out/C_shorts.mp4'));
    }
    File('$out/times.txt').writeAsStringSync(times.toString());
  }, skip: out == null ? 'set RENDER_OUT' : false, timeout: const Timeout(Duration(minutes: 10)));
}
