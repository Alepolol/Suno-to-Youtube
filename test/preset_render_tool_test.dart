// Dev tool, not a normal test: draws real lyric frames for every preset
// and writes the FFmpeg commands, so the looks can be checked on a computer.
// Runs only when RENDER_OUT is set:  RENDER_OUT=/tmp/x flutter test test/preset_render_tool_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/lyric_line.dart';
import 'package:suno_to_youtube/models/style/lyric_font.dart';
import 'package:suno_to_youtube/models/style/presets.dart';
import 'package:suno_to_youtube/services/render/lyric_painter.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';
import 'package:suno_to_youtube/services/render/video_encoder.dart';

void main() {
  final out = Platform.environment['RENDER_OUT'];
  test('render presets', () async {
    for (final f in LyricFont.values) {
      final file = File('assets/fonts/${_file(f.family)}');
      final loader = FontLoader(f.family)..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
      await loader.load();
    }
    const w = 1440, h = 1920;
    final lines = [
      const LyricLine(text: 'We had big plans on a borrowed table', start: 0.5, end: 3.4),
      const LyricLine(text: 'I loved you most when you were dreaming', start: 3.6, end: 7.5),
      const LyricLine(text: 'So thank you', start: 7.7, end: 9.9),
    ];
    final jobs = <Map<String, Object>>[];
    for (var i = 0; i < StylePreset.all.length; i++) {
      final p = StylePreset.all[i];
      final dir = Directory('$out/p$i')..createSync(recursive: true);
      final ov = await LyricPainter.paintAll(lines, style: p.style, width: w, height: h, folder: dir.path, fps: 20, aboveWaveform: true);
      final blank = await LyricPainter.paintBlank(style: p.style, width: w, height: h, folder: dir.path, aboveWaveform: true);
      File('${dir.path}/lyrics.txt').writeAsStringSync(buildLyricPlaylist(ov, blankPath: blank, songSeconds: 10));
      jobs.add({
        'name': p.name,
        'frames': ov.length,
        'args': buildMainCommand(encoder: VideoEncoder.basic,
          framedImages: ['$out/bg.png'],
          width: w,
          height: h,
          audioPath: '$out/song.mp3',
          audioStart: 60,
          seconds: 10,
          fps: 20,
          waveform: true,
          waveStyle: p.style.wave,
          waveStart: p.style.theme.waveStart,
          waveEnd: p.style.theme.waveEnd,
          lyricPlaylistPath: '${dir.path}/lyrics.txt',
          lyricTop: lyricBand(h, aboveWaveform: true, position: p.style.position).top,
          outPath: '${dir.path}/out.mp4',
        ),
      });
    }
    File('$out/jobs.json').writeAsStringSync(jsonEncode(jobs));
  }, skip: out == null ? 'set RENDER_OUT to run' : false);
}

String _file(String family) => Directory('assets/fonts')
    .listSync()
    .map((e) => e.path.split('/').last)
    .firstWhere((n) => n.startsWith(family) && n.endsWith('.ttf'));
