/// Ways to turn the finished frames into a video file, best first.
///
/// We use the phone's own H.264 encoder. The one we used before (x264) is
/// GPL software: shipping it means publishing the whole app's source code.
///
/// Phones differ, so there are backups. [EncoderCheck] tests them in this
/// order and uses the first one that really works.
enum VideoEncoder {
  /// The phone's default H.264 encoder, normally its video chip (fast).
  phone,

  /// Android's own software H.264 encoder (slower, on nearly every phone).
  androidSoftware,

  /// The same thing under the name older phones use.
  androidSoftwareOld,

  /// FFmpeg's built-in MPEG-4 encoder. Older format and bigger files, but
  /// it needs nothing from the phone, and YouTube accepts it.
  basic;

  /// The next one to try when this one fails, or null after the last.
  VideoEncoder? get next => index + 1 < values.length ? values[index + 1] : null;

  /// How pixels must be laid out. Many phones' video chips only take nv12.
  String get pixelFormat => this == basic ? 'yuv420p' : 'nv12';

  /// FFmpeg settings for this encoder. [bitrate] is in bits per second.
  List<String> args({required int bitrate, required int fps}) {
    if (this == basic) return ['-c:v', 'mpeg4', '-q:v', '3', '-g', '${fps * 2}'];
    return [
      '-c:v', 'h264_mediacodec',
      ...switch (this) {
        androidSoftware => ['-codec_name', 'c2.android.avc.encoder'],
        androidSoftwareOld => ['-codec_name', 'OMX.google.h264.encoder'],
        _ => const <String>[],
      },
      // Variable bitrate: calm scenes use less, so files stay smaller.
      '-b:v', '$bitrate', '-bitrate_mode', 'vbr',
      '-g', '${fps * 2}', // a full picture every 2 seconds, so skipping is quick
    ];
  }
}

/// How much data per second the video gets. The phone's encoder can't aim
/// for a quality level like x264 did, so we choose by size and content:
/// a still cover needs little, real film needs the most.
/// At 1080p: 2 Mbps still, 5 Mbps moving picture, 8 Mbps film.
int videoBitrate({required int width, required int height, required bool moving, required bool film}) {
  final at1080p = film ? 8000000 : (moving ? 5000000 : 2000000);
  final scaled = at1080p * (width * height) / (1920 * 1080);
  return scaled.round().clamp(1000000, 12000000);
}

/// For in-between clips that get compressed again later: near-lossless,
/// quick, and the same on every phone.
const draftClipArgs = ['-c:v', 'mpeg4', '-q:v', '2', '-g', '15'];
