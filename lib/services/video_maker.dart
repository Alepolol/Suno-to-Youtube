import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/return_code.dart';
import 'package:path_provider/path_provider.dart';

import '../utils/file_names.dart';
import 'frame_filter.dart';
import 'frame_options.dart';

/// Turns one song + one picture into a YouTube-ready MP4, right on the phone.
class VideoMaker {
  /// 2 pictures per second is plenty for a still image and keeps the
  /// render fast and the file small.
  static const _fps = 2;

  int? _sessionId;

  /// Builds the video and returns where it was saved.
  /// [onProgress] gets a number from 0.0 to 1.0 while it works.
  Future<String> make({
    required String audioPath,
    required String imagePath,
    required String title,
    required VideoShape shape,
    required FitStyle fit,
    required void Function(double) onProgress,
  }) async {
    final seconds = await _durationSeconds(audioPath);
    final outPath = await _outputPath(title);

    final args = <String>[
      '-y', // overwrite an older video with the same name
      '-loop', '1', '-framerate', '$_fps', '-i', imagePath, // the picture, repeated
      '-i', audioPath, // the song
      '-filter_complex', buildFrameFilter(shape, fit),
      '-map', '[v]', '-map', '1:a',
      '-c:v', 'libx264', '-preset', 'veryfast', '-tune', 'stillimage',
      '-crf', '20', '-r', '$_fps',
      ..._audioArgs(audioPath),
      // Stop exactly when the song ends. If we couldn't read the length,
      // fall back to "stop when the shortest input ends".
      if (seconds != null) ...['-t', seconds.toStringAsFixed(3)] else '-shortest',
      '-movflags', '+faststart', // lets YouTube start processing sooner
      outPath,
    ];

    final done = Completer<String>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      (session) async {
        final code = await session.getReturnCode();
        if (ReturnCode.isSuccess(code)) {
          done.complete(outPath);
        } else if (ReturnCode.isCancel(code)) {
          done.completeError(const VideoCancelled());
        } else {
          final logs = await session.getLogsAsString();
          done.completeError(VideoFailed(_lastLines(logs)));
        }
      },
      null,
      (stats) {
        if (seconds == null || seconds <= 0) return;
        final p = stats.getTime() / (seconds * 1000);
        onProgress(p.clamp(0.0, 1.0));
      },
    );
    _sessionId = session.getSessionId();
    return done.future;
  }

  /// Stops a render that's in progress.
  Future<void> cancel() async {
    final id = _sessionId;
    if (id != null) await FFmpegKit.cancel(id);
  }

  /// MP3/M4A/AAC go in untouched (no quality loss).
  /// Anything else (like WAV) is converted to high-quality AAC.
  List<String> _audioArgs(String audioPath) {
    const copyable = {'mp3', 'm4a', 'aac'};
    if (copyable.contains(extensionOf(audioPath))) {
      return ['-c:a', 'copy'];
    }
    return ['-c:a', 'aac', '-b:a', '320k'];
  }

  Future<double?> _durationSeconds(String audioPath) async {
    final session = await FFprobeKit.getMediaInformation(audioPath);
    final raw = session.getMediaInformation()?.getDuration();
    return raw == null ? null : double.tryParse(raw);
  }

  Future<String> _outputPath(String title) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/videos');
    await folder.create(recursive: true);
    return '${folder.path}/${safeFileName(title)}.mp4';
  }

  String _lastLines(String logs) {
    final lines = logs.trim().split('\n');
    final start = lines.length > 12 ? lines.length - 12 : 0;
    return lines.sublist(start).join('\n');
  }
}

/// The user pressed Cancel.
class VideoCancelled implements Exception {
  const VideoCancelled();
}

/// FFmpeg gave up. [details] holds the end of its log for troubleshooting.
class VideoFailed implements Exception {
  const VideoFailed(this.details);
  final String details;
  @override
  String toString() => 'Video failed:\n$details';
}
