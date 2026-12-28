import 'ffmpeg_runner.dart';
import 'video_encoder.dart';

/// Tests the phone's video encoders before a long render.
///
/// Encodes 10 frames of the user's own picture, then compares the result
/// with the original. That catches an encoder that refuses this video size,
/// and also one that "works" but gives green or skewed pictures. Takes about
/// a second, and is remembered per video size until the app is closed.
class EncoderCheck {
  static final _good = <String, VideoEncoder>{};
  static final _bad = <VideoEncoder>{};

  /// The lowest likeness score (PSNR, in dB) that counts as "same picture".
  /// In our tests a good copy scored 49, swapped colours 24, a skewed one 15.
  static const minScore = 26.0;

  /// The best encoder that works for this size. [picture] is the framed cover.
  static Future<VideoEncoder> pick(FfmpegRunner runner, String picture, int width, int height, String folder) async {
    final key = '${width}x$height';
    final known = _good[key];
    if (known != null && !_bad.contains(known)) return known;
    for (final e in VideoEncoder.values) {
      if (_bad.contains(e)) continue;
      if (e == VideoEncoder.basic) return e; // the last resort needs no test
      if (await _works(runner, e, picture, width, height, '$folder/encoder_test.mp4')) return _good[key] = e;
    }
    return VideoEncoder.basic;
  }

  /// Stop using [e] until the app is restarted (it broke during a render).
  static void avoid(VideoEncoder e) => _bad.add(e);

  static Future<bool> _works(FfmpegRunner runner, VideoEncoder e, String picture, int w, int h, String out) async {
    try {
      await runner.run(testEncodeCommand(e, picture, w, h, out));
      final log = await runner.run(compareCommand(out, picture), wantLog: true);
      final score = scoreFrom(log);
      return score != null && score >= minScore;
    } on VideoFailed {
      return false; // try the next encoder
    }
  }

  static List<String> testEncodeCommand(VideoEncoder e, String picture, int w, int h, String out) => [
        '-y', '-i', picture,
        '-filter_complex', '[0:v]loop=loop=9:size=1,setpts=N/10/TB,setsar=1,format=${e.pixelFormat}[v]',
        '-map', '[v]',
        ...e.args(bitrate: videoBitrate(width: w, height: h, moving: true, film: true), fps: 10),
        '-r', '10', out,
      ];

  static List<String> compareCommand(String video, String picture) => [
        '-i', video, '-i', picture,
        '-filter_complex', '[0:v]format=yuv420p[a];[1:v]format=yuv420p[b];[a][b]psnr',
        '-f', 'null', '-',
      ];

  /// Reads "average:38.12" from FFmpeg's log ("inf" = identical).
  static double? scoreFrom(String log) {
    final m = RegExp(r'PSNR .*average:(inf|[\d.]+)').firstMatch(log)?.group(1);
    if (m == null) return null;
    return m == 'inf' ? double.infinity : double.tryParse(m);
  }
}
