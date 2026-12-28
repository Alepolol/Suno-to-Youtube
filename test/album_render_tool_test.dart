// Dev tool: joins three songs and renders an album video with the app's own
// recipes, using the computer's FFmpeg. Runs only with ALBUM_OUT set.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/album_track.dart';
import 'package:suno_to_youtube/models/style/lyric_font.dart';
import 'package:suno_to_youtube/models/style/presets.dart';
import 'package:suno_to_youtube/services/render/album_audio.dart';
import 'package:suno_to_youtube/services/render/lyric_painter.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';
import 'package:suno_to_youtube/services/render/video_encoder.dart';
import 'package:suno_to_youtube/utils/album_timeline.dart';

void main() {
  final out = Platform.environment['ALBUM_OUT'];
  test('album render', () async {
    Future<void> ff(List<String> args) async {
      final r = await Process.run('ffmpeg', ['-loglevel', 'error', ...args]);
      if (r.exitCode != 0) throw 'ffmpeg failed: ${r.stderr}';
    }

    Future<double> dur(String p) async {
      final r = await Process.run('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', p]);
      return double.parse((r.stdout as String).trim());
    }

    for (final f in LyricFont.values) {
      final name = Directory('assets/fonts').listSync().map((e) => e.path).firstWhere((n) => n.contains('/${f.family}') && n.endsWith('.ttf'));
      await (FontLoader(f.family)..addFont(Future.value(ByteData.sublistView(File(name).readAsBytesSync())))).load();
    }
    final files = ['s1art.mp3', 's2.m4a', 's3.wav'];
    final names = ['Ilham', 'Sarging', 'Too Shiny'];
    final tracks = [
      for (var i = 0; i < 3; i++) AlbumTrack(path: '$out/${files[i]}', name: names[i], seconds: await dur('$out/${files[i]}')),
    ];
    await ff(buildAlbumJoinCommand([for (final t in tracks) t.path], '$out/album.m4a'));
    final total = await dur('$out/album.m4a');
    final style = StylePreset.all.firstWhere((p) => p.name == 'Ember Fire').style.copyWith(lyricY: 0.3);
    final lines = songNameLines(tracks);
    final ov = await LyricPainter.paintAll(lines, style: style, width: 1080, height: 1920, folder: out!, fps: 20, aboveWaveform: true);
    final blank = await LyricPainter.paintBlank(style: style, width: 1080, height: 1920, folder: out, aboveWaveform: true);
    File('$out/lyrics.txt').writeAsStringSync(buildLyricPlaylist(ov, blankPath: blank, songSeconds: total));
    await ff(buildMainCommand(encoder: VideoEncoder.basic, 
      framedImages: ['$out/frame.png'], width: 1080, height: 1920, audioPath: '$out/album.m4a', seconds: total, fps: 20,
      waveform: true, waveStyle: style.wave, waveStart: style.theme.waveStart, waveEnd: style.theme.waveEnd,
      lyricPlaylistPath: '$out/lyrics.txt',
      lyricTop: lyricBand(1920, aboveWaveform: true, position: style.position, lyricY: style.lyricY).top,
      outPath: '$out/album.mp4'));
    File('$out/info.txt').writeAsStringSync('tracks: ${[for (final t in tracks) t.seconds]}\ntotal: $total\n${albumTracklist(tracks)}\n');
  }, skip: out == null ? 'set ALBUM_OUT' : false, timeout: const Timeout(Duration(minutes: 5)));
}
