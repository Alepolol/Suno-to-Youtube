import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/render_job.dart';
import '../utils/file_names.dart';
import 'render/ffmpeg_runner.dart';
import 'render/album_audio.dart';
import 'render/encoder_check.dart';
import 'render/video_encoder.dart';
import 'render/frame_filter.dart';
import 'render/video_background.dart';
import 'render/video_frame_filter.dart';
import 'render/lyric_painter.dart';
import 'render/title_card_painter.dart';
import 'render/main_command.dart';
import 'render/beat_audio.dart';
import 'render/beat_commands.dart';

export 'render/ffmpeg_runner.dart' show VideoCancelled, VideoFailed;

/// Turns a [RenderJob] into a YouTube-ready MP4, right on the phone.
///
/// Step 1: each picture is framed once (blur, bars, shade) into a PNG.
/// Step 2: lyric lines are drawn as transparent PNGs (if any).
/// Step 3: the framed picture(s), song, waveform and lyrics become the video.
class VideoMaker {
  /// Progress label of the main (longest) stage.
  static const mainStage = 'Making your video';
  FfmpegRunner _runner = FfmpegRunner();

  /// Builds the video and returns where it was saved.
  /// [onProgress] gets a number from 0.0 to 1.0 and a short description
  /// of what's happening ("Drawing lyrics 12/61"), so it never looks frozen.
  /// [onNeedsApp] is called if the phone won't draw lyrics in the background
  /// and the user needs to open the app for a moment.
  Future<String> make(
    RenderJob job, {
    required void Function(double, String) onProgress,
    void Function()? onNeedsApp,
  }) async {
    _runner = FfmpegRunner();
    final work = await _workFolder();
    // Album: join the songs into one track first (see album_audio.dart).
    var audioPath = job.audioPath;
    if (job.isAlbum) {
      audioPath = '$work/album.m4a';
      final total = job.albumSeconds;
      onProgress(0, 'Joining your songs');
      await _runner.run(buildAlbumJoinCommand(job.albumTracks, audioPath), onTimeMs: (ms) {
        if (total > 0) onProgress(0.03 * (ms / 1000 / total).clamp(0.0, 1.0), 'Joining your songs');
      });
    }
    final seconds = job.clipSeconds ?? await FfmpegRunner.durationSeconds(audioPath);
    final lyrics = job.lyrics;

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
        onNeedsApp: onNeedsApp,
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

    // Video background (Pro): frame the clip(s) and fix HDR colours.
    final bg = job.hasVideo
        ? await _prepareVideo(job, work, w!, h!, seconds, (p, s) => onProgress(0.05 + 0.05 * p, s))
        : null;

    // Title card picture (Pro).
    String? titleCard;
    if (job.titleCard) {
      _runner.checkCancelled();
      titleCard = await TitleCardPainter.paint(title: job.title, style: job.style, width: w!, height: h!, folder: work);
    }

    // Beat effects (Pro): find the beats, then write FFmpeg's timetable.
    String? beatCommands;
    final beat = job.beat;
    if (beat != null) {
      _runner.checkCancelled();
      onProgress(0.1, 'Finding the beats');
      final beats = await beatsOf(_runner,
          audioPath: audioPath, folder: work, start: job.audioStart, seconds: job.clipSeconds ?? seconds);
      beatCommands = '$work/beats.txt';
      await File(beatCommands).writeAsString(buildBeatCommands(beats, beat, width: w!, zoom: job.zoom));
    }

    // Step 3: the main video. Counts as the remaining 90%.
    const stage = mainStage;
    onProgress(0.1, stage);
    final outPath = await _outputPath(job.isShorts ? '${job.title} Shorts' : job.title);
    List<String> commandFor(VideoEncoder encoder) => buildMainCommand(
      encoder: encoder,
      framedImages: framed,
      width: w!,
      height: h!,
      audioPath: audioPath,
      audioStart: job.audioStart,
      fadeEdges: job.isShorts,
      seconds: seconds,
      fps: job.fps,
      waveform: job.waveform,
      waveStyle: job.style.wave,
      waveStart: job.style.theme.waveStart,
      waveEnd: job.style.theme.waveEnd,
      lyricPlaylistPath: playlist,
      lyricTop: lyricBand(h, aboveWaveform: job.waveform, position: job.style.position, lyricY: job.style.lyricY).top,
      zoom: job.zoom,
      beat: beatCommands == null ? null : beat,
      beatCommandsPath: beatCommands,
      titleCardPath: titleCard,
      outPath: outPath,
      backgroundVideo: bg?.input,
      videoFrameFilter: bg?.filter,
      shadeMaskPath: bg?.shadeMask,
      backgroundIsPlaylist: bg?.isPlaylist ?? false,
    );
    // Phones differ, so test the encoder on a few frames first. If it still
    // gives up halfway, carry on with the next one instead of failing.
    var encoder = await EncoderCheck.pick(_runner, framed.first, w!, h!, work);
    while (true) {
      try {
        await _runner.run(commandFor(encoder), onTimeMs: (ms) {
          if (seconds == null || seconds <= 0) return;
          onProgress((0.1 + 0.9 * ms / (seconds * 1000)).clamp(0.0, 1.0), stage);
        });
        return outPath;
      } on VideoFailed catch (e) {
        final next = encoder.next;
        if (!e.encoderProblem || next == null) rethrow;
        EncoderCheck.avoid(encoder);
        encoder = next;
      }
    }
  }

  /// Gets the background video(s) ready for the main step.
  /// One clip is used straight from the phone. Several clips are each
  /// framed and colour-fixed once into the scratch folder, then listed
  /// (repeated as often as needed) so they play back to back for the whole song.
  Future<_VideoBg> _prepareVideo(RenderJob job, String work, int w, int h, double? seconds,
      void Function(double, String) onProgress) async {
    final clips = job.backgroundVideos;
    final fps = job.fps;

    // Shade layer, made once from the framed picture (only its size matters).
    String? mask;
    final shade = Shade(top: job.shadeTop, middle: job.shadeMiddle, bottom: job.shadeBottom);
    if (!shade.isNone) {
      mask = '$work/shade.png';
      await _runner.run(['-y', '-i', '$work/framed_0.png', '-filter_complex', shadeMaskFilter(shade),
          '-map', '[v]', '-frames:v', '1', mask]);
    }

    if (clips.length == 1) {
      onProgress(0, 'Preparing your video');
      final fix = await VideoBackground.colourFix(await VideoBackground.hdrKind(clips[0]), work);
      return _VideoBg(clips[0], buildVideoFrameFilter(width: w, height: h, fit: job.fit, fps: fps, colourFix: fix), mask, false);
    }

    final prepared = <(String, double)>[];
    for (var i = 0; i < clips.length; i++) {
      final label = 'Preparing clip ${i + 1} of ${clips.length}';
      onProgress(i / clips.length, label);
      final fix = await VideoBackground.colourFix(await VideoBackground.hdrKind(clips[i]), work);
      final full = await FfmpegRunner.durationSeconds(clips[i]);
      // Never prepare more of a clip than the song can show: anything past
      // the song's length is never played, so encoding it only wastes time.
      final cap = seconds != null && seconds > 0 ? seconds : null;
      final len = full != null && cap != null && cap < full ? cap : full;
      final out = '$work/clip_$i.mp4';
      await _runner.run([
        '-y',
        if (cap != null) ...['-t', cap.toStringAsFixed(2)],
        '-i', clips[i],
        '-filter_complex',
        buildVideoFrameFilter(width: w, height: h, fit: job.fit, fps: fps, colourFix: fix, output: '[v]', toYuv: true),
        '-map', '[v]', '-an',
        // Fast and near-lossless: it gets compressed properly in the main step.
        ...draftClipArgs,
        out,
      ], onTimeMs: (ms) {
        if (len == null || len <= 0) return;
        onProgress((i + (ms / 1000 / len).clamp(0.0, 1.0)) / clips.length, label);
      });
      final made = await FfmpegRunner.durationSeconds(out);
      if (made != null && made > 0.05) prepared.add((out, made));
    }
    if (prepared.isEmpty) throw const VideoFailed('None of the video clips could be read.');
    final list = '$work/clips.txt';
    await File(list).writeAsString(buildClipPlaylist(prepared, songSeconds: seconds));
    return _VideoBg(list, '[0:v]fps=$fps,setsar=1[p0]', mask, true);
  }

  /// Stops a render that's in progress.
  Future<void> cancel() => _runner.cancel();

  /// A fresh scratch folder for this render's in-between files.
  Future<String> _workFolder() async {
    final tmp = await getTemporaryDirectory();
    final dir = Directory('${tmp.path}/render');
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    return dir.path;
  }

  Future<String> _outputPath(String title) async {
    // App "files" folder: the one our share code can hand to YouTube.
    final dir = await getApplicationSupportDirectory();
    final folder = Directory('${dir.path}/videos');
    await folder.create(recursive: true);
    await removeOldVideos(folder);
    return '${folder.path}/${safeFileName(title)}.mp4';
  }
}

/// Deletes finished videos older than [keep] from the app's own folder, so
/// it doesn't fill up the phone. Copies saved to the Gallery are separate
/// and never touched. A week leaves YouTube plenty of time to upload.
Future<void> removeOldVideos(Directory folder, {Duration keep = const Duration(days: 7)}) async {
  final limit = DateTime.now().subtract(keep);
  await for (final f in folder.list()) {
    try {
      if (f is File && (await f.lastModified()).isBefore(limit)) await f.delete();
    } catch (_) {} // never stop a new video because an old one won't delete
  }
}

/// A background video ready for the main step.
class _VideoBg {
  const _VideoBg(this.input, this.filter, this.shadeMask, this.isPlaylist);
  final String input;
  final String filter;
  final String? shadeMask;
  final bool isPlaylist;
}
