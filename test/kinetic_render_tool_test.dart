// Dev tool: renders the start of a real song with real AI word timings.
// Runs only with RENDER_OUT set.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/style/lyric_font.dart';
import 'package:suno_to_youtube/models/style/presets.dart';
import 'package:suno_to_youtube/services/render/lyric_painter.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';
import 'package:suno_to_youtube/services/render/video_encoder.dart';
import 'package:suno_to_youtube/services/render/title_card_painter.dart';
import 'package:suno_to_youtube/utils/lyric_align.dart';
import 'package:suno_to_youtube/utils/lyric_text.dart';

void main() {
  final out = Platform.environment['RENDER_OUT'];
  test('kinetic render', () async {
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
    final lines = timeLines(texts, r.starts, lastEnd: 221, wordOffsets: offsets).where((l) => l.start < 30).toList();
    File('$out/lines.json').writeAsStringSync(jsonEncode([
      for (final l in lines) {'text': l.text, 'start': l.start, 'end': l.end, 'words': l.words},
    ]));
    const w = 1440, h = 1920;
    final jobs = <Map<String, Object>>[];
    for (final name in ['Kinetic', 'Kinetic Neon', 'Karaoke Night', 'FULL']) {
      final full = name == 'FULL';
      final style = StylePreset.all.firstWhere((p) => p.name == (full ? 'Kinetic' : name)).style;
      final dir = Directory('$out/${name.replaceAll(' ', '_')}')..createSync(recursive: true);
      final ov = await LyricPainter.paintAll(lines, style: style, width: w, height: h, folder: dir.path, fps: 20, aboveWaveform: true);
      final blank = await LyricPainter.paintBlank(style: style, width: w, height: h, folder: dir.path, aboveWaveform: true);
      File('${dir.path}/lyrics.txt').writeAsStringSync(buildLyricPlaylist(ov, blankPath: blank, songSeconds: 30));
      final title = full
          ? await TitleCardPainter.paint(title: 'Thank You Awak - Optimist B (Lyric Video)', style: style, width: w, height: h, folder: dir.path)
          : null;
      jobs.add({
        'name': name,
        'frames': ov.length,
        'args': buildMainCommand(encoder: VideoEncoder.basic,
          framedImages: ['$out/bg.png'], width: w, height: h, audioPath: '$out/song.mp3', seconds: 30, fps: 20,
          waveform: true, waveStyle: style.wave, waveStart: style.theme.waveStart, waveEnd: style.theme.waveEnd,
          lyricPlaylistPath: '${dir.path}/lyrics.txt',
          lyricTop: lyricBand(h, aboveWaveform: true, position: style.position).top,
          zoom: full,
          titleCardPath: title,
          outPath: '${dir.path}/out.mp4'),
      });
    }
    File('$out/jobs.json').writeAsStringSync(jsonEncode(jobs));
  }, skip: out == null ? 'set RENDER_OUT' : false);
}
