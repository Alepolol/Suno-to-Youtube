import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/lyric_line.dart';
import '../models/render_job.dart';
import '../utils/file_names.dart';
import 'render/ffmpeg_runner.dart';
import 'render/frame_filter.dart';
import 'render/lyric_painter.dart';
import 'render/main_command.dart';

export 'render/ffmpeg_runner.dart' show VideoCancelled, VideoFailed;

/// Turns a [RenderJob] into a YouTube-ready MP4, right on the phone.
///
/// Step 1: each picture is framed once (blur, bars, shade) into a PNG.
/// Step 2: lyric lines are drawn as transparent PNGs (if any).
/// Step 3: the framed picture(s), song, waveform and lyrics become the video.
class VideoMaker {
  FfmpegRunner _runner = FfmpegRunner();

  /// Builds the video and returns where it was saved.
  /// [onProgress] gets a number from 0.0 to 1.0 and a short description
  /// of what's happening ("Drawing lyrics 12/61"), so it never looks frozen.
  Future<String> make(RenderJob job, {required void Function(double, String) onProgress}) async {
    _runner = FfmpegRunner();
    final work = await _workFolder();
    final songSeconds = await FfmpegRunner.durationSeconds(job.audioPath);
    // A preview is a 10-second slice; lyric times shift to match it.
    final start = job.previewStart ?? 0;
    final seconds = job.isPreview
        ? (songSeconds == null ? RenderJob.previewSeconds : (songSeconds - start).clamp(1.0, RenderJob.previewSeconds))
        : songSeconds;
    final lyrics = job.isPreview ? _sliceLyrics(job.lyrics, start, seconds!) : job.lyrics;

    // Step 1: frame every picture. Counts as the first 5% of progress.
    onProgress(0, 'Preparing your picture');
    final framed = <String>[];
    int? w, h;
    for (var i = 0; i < job.imagePaths.length; i++) {
      final out = '$work/framed_$i.png';
      final filter = buildFrameFilter(job.shape, job.fit,
          width: w, height: h, shade: Shade(top: job.shadeTop, middle: job.shadeMiddle, bottom: job.shadeBottom));
      await _runner.run([
        '-y', '-i', job.imagePaths[i],
        '-filter_complex', filter, '-map', '[v]',
        '-frames:v', '1', out,
      ]);
      framed.add(out);
      // The first picture decides the frame size for the rest
      // (matters for "Same as photo" slideshows).
      if (i == 0) {
        final size = await FfmpegRunner.imageSize(out);
        if (size == null) throw const VideoFailed('Could not read the framed picture size.');
        (w, h) = size;
      }
      onProgress(0.05 * (i + 1) / job.imagePaths.length,
          job.isSlideshow ? 'Preparing photo ${i + 1} of ${job.imagePaths.length}' : 'Preparing your picture');
    }

    // Step 2: draw lyric lines (5% to 10%) and list when each one shows.
    String? playlist;
    if (lyrics.isNotEmpty) {
      final overlays = await LyricPainter.paintAll(
        lyrics,
        style: job.style,
        fps: job.fps,
        width: w!,
        height: h!,
        folder: work,
        aboveWaveform: job.waveform,
        onLine: (done, total) => onProgress(0.05 + 0.05 * done / total, 'Drawing lyrics $done of $total'),
      );
      _runner.checkCancelled();
      final blank = await LyricPainter.paintBlank(
          style: job.style, width: w, height: h, folder: work, aboveWaveform: job.waveform);
      playlist = '$work/lyrics.txt';
      await File(playlist).writeAsString(
          buildLyricPlaylist(overlays, blankPath: blank, songSeconds: seconds ?? overlays.last.end + 5));
    }

    // Step 3: the main video. Counts as the remaining 90%.
    final stage = job.isPreview ? 'Making your preview' : 'Making your video';
    onProgress(0.1, stage);
    final outPath = job.isPreview ? '$work/preview.mp4' : await _outputPath(job.title);
    final args = buildMainCommand(
      framedImages: framed,
      width: w!,
      height: h!,
      audioPath: job.audioPath,
      audioStart: start,
      seconds: seconds,
      fps: job.fps,
      waveform: job.waveform,
      waveStyle: job.style.wave,
      waveStart: job.style.theme.waveStart,
      waveEnd: job.style.theme.waveEnd,
      lyricPlaylistPath: playlist,
      lyricTop: lyricBand(h, aboveWaveform: job.waveform, position: job.style.position).top,
      outPath: outPath,
    );
    await _runner.run(args, onTimeMs: (ms) {
      if (seconds == null || seconds <= 0) return;
      onProgress((0.1 + 0.9 * ms / (seconds * 1000)).clamp(0.0, 1.0), stage);
    });
    return outPath;
  }

  /// Lyric lines that fall inside a preview slice, with times moved so the
  /// slice starts at 0.
  static List<LyricLine> _sliceLyrics(List<LyricLine> all, double start, double length) => [
        for (final l in all)
          if (l.end > start && l.start < start + length)
            LyricLine(
              text: l.text,
              start: (l.start - start).clamp(0.0, length),
              end: (l.end - start).clamp(0.0, length),
            ),
      ];

  /// Stops a render that's in progress.
  Future<void> cancel() => _runner.cancel();

  /// A fresh scratch folder for this render's in-between files.
  Future<String> _workFolder() async {
    final tmp = await getTemporaryDirectory();
    final dir = Directory('${tmp.path}/render');
    if (await dir.exists()) await dir.delete(recursive: true);
    // (also clears the last preview clip)
    await dir.create(recursive: true);
    return dir.path;
  }

  Future<String> _outputPath(String title) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/videos');
    await folder.create(recursive: true);
    return '${folder.path}/${safeFileName(title)}.mp4';
  }
}
