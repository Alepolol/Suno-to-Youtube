import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/services/render/ffmpeg_runner.dart';

void main() {
  test('error screen skips repeated warnings so the real error shows', () {
    final spam = List.filled(40, '[mov,mp4 @ 0xb4] Ignoring duplicate CLLI/COLL').join('\n');
    final logs = 'Input #0\n$spam\nfoo\nfoo\nConversion failed!';
    expect(FfmpegRunner.lastLines(logs), 'Input #0\nfoo\nConversion failed!');
  });
}
