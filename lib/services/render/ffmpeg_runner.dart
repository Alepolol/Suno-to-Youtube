import 'dart:async';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';

/// The user pressed Cancel.
class VideoCancelled implements Exception {
  const VideoCancelled();
}

/// FFmpeg gave up. [details] holds the end of its log for troubleshooting.
class VideoFailed implements Exception {
  const VideoFailed(this.details, {this.encoderProblem = false});
  final String details;

  /// The phone's video encoder gave up (not the song or the picture), so
  /// it's worth trying another encoder.
  final bool encoderProblem;
  @override
  String toString() => 'Video failed:\n$details';
}

/// Runs FFmpeg commands one at a time and lets the current one be cancelled.
class FfmpegRunner {
  int? _sessionId;
  bool _cancelled = false;

  /// Runs one command. [onTimeMs] reports how far into the video it is.
  /// Gives back FFmpeg's log when [wantLog] is on (used by the encoder check).
  Future<String> run(List<String> args, {void Function(int ms)? onTimeMs, bool wantLog = false}) async {
    if (_cancelled) throw const VideoCancelled();
    final done = Completer<String>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      (session) async {
        final code = await session.getReturnCode();
        if (ReturnCode.isSuccess(code)) {
          done.complete(wantLog ? await session.getLogsAsString() : '');
        } else if (ReturnCode.isCancel(code) || _cancelled) {
          done.completeError(const VideoCancelled());
        } else {
          final logs = await session.getLogsAsString();
          done.completeError(VideoFailed(lastLines(logs), encoderProblem: isEncoderProblem(logs)));
        }
      },
      null,
      onTimeMs == null ? null : (stats) => onTimeMs(stats.getTime()),
    );
    _sessionId = session.getSessionId();
    return done.future;
  }

  /// Stops whatever is running and refuses to start anything new.
  /// Cancels every FFmpeg job, not just the last one, so nothing is left
  /// running in the background after Cancel.
  Future<void> cancel() async {
    _cancelled = true;
    final id = _sessionId;
    if (id != null) await FFmpegKit.cancel(id);
    await FFmpegKit.cancel();
  }

  /// Throws if Cancel was pressed (for steps that aren't FFmpeg jobs).
  void checkCancelled() {
    if (_cancelled) throw const VideoCancelled();
  }

  /// Length of a song in seconds, or null if it can't be read.
  static Future<double?> durationSeconds(String path) async {
    final session = await FFprobeKit.getMediaInformation(path);
    final raw = session.getMediaInformation()?.getDuration();
    return raw == null ? null : double.tryParse(raw);
  }

  /// Width and height of a picture, or null if it can't be read.
  static Future<(int, int)?> imageSize(String path) async {
    final session = await FFprobeKit.getMediaInformation(path);
    final streams = session.getMediaInformation()?.getStreams() ?? const [];
    for (final s in streams) {
      final w = s.getWidth(), h = s.getHeight();
      if (w != null && h != null) return (w, h);
    }
    return null;
  }

  /// Does this failed log blame the phone's video encoder?
  /// Only real complaints count: the encoder's name is in every normal log.
  static bool isEncoderProblem(String logs) =>
      RegExp(r'(h264_mediacodec @.*(error|fail|could not))|error while opening encoder', caseSensitive: false)
          .hasMatch(logs);

  /// The end of FFmpeg's log, for the error screen. Harmless warnings that
  /// repeat (like "Ignoring duplicate CLLI/COLL" from HDR phone videos) and
  /// repeated lines are dropped first, so the real error isn't pushed off.
  static String lastLines(String logs) {
    final kept = <String>[];
    for (final line in logs.trim().split('\n')) {
      if (line.contains('Ignoring duplicate')) continue;
      if (kept.isNotEmpty && kept.last == line) continue;
      kept.add(line);
    }
    final start = kept.length > 12 ? kept.length - 12 : 0;
    return kept.sublist(start).join('\n');
  }
}
