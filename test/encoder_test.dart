import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/services/render/encoder_check.dart';
import 'package:suno_to_youtube/services/render/ffmpeg_runner.dart';
import 'package:suno_to_youtube/services/render/video_encoder.dart';

void main() {
  test('no GPL parts of FFmpeg anywhere in the app', () {
    final gpl = RegExp(r'''['"]lib(x264|x265|xvid|vidstab)|boxblur=|_gpl''');
    for (final f in [...Directory('lib').listSync(recursive: true).whereType<File>(), File('pubspec.lock')]) {
      expect(gpl.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('every encoder leads to the next and ends at the basic one', () {
    var e = VideoEncoder.phone;
    while (e.next != null) {
      e = e.next!;
    }
    expect(e, VideoEncoder.basic);
  });

  test('bitrate follows size and content', () {
    int rate(int w, int h, {bool moving = false, bool film = false}) =>
        videoBitrate(width: w, height: h, moving: moving, film: film);
    expect(rate(1920, 1080), 2000000);
    expect(rate(1080, 1920, moving: true), 5000000);
    expect(rate(1920, 1080, moving: true, film: true), 8000000);
    expect(rate(320, 240), 1000000);
  });

  test('reads the likeness score', () {
    expect(EncoderCheck.scoreFrom('[Parsed_psnr_2 @ 0x1] PSNR y:40.1 u:44 v:45 average:41.25 min:40 max:42'), 41.25);
    expect(EncoderCheck.scoreFrom('PSNR y:inf average:inf min:inf'), double.infinity);
    expect(EncoderCheck.scoreFrom('nothing here'), isNull);
  });

  test('only real encoder complaints switch encoder', () {
    expect(FfmpegRunner.isEncoderProblem('[h264_mediacodec @ 0xb4] MediaCodec configure failed, Generic error'), isTrue);
    expect(FfmpegRunner.isEncoderProblem('[vost#0:0/h264_mediacodec @ 0xb4] Error submitting video frame to the encoder'), isTrue);
    expect(FfmpegRunner.isEncoderProblem('Stream #0:0 -> #0:0 (h264 -> h264_mediacodec)\nsong.mp3: Invalid data'), isFalse);
  });
}
