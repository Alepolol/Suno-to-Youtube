import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import '../../utils/lyric_align.dart';
import '../../utils/lyric_text.dart';
import '../background_render.dart';
import '../render/ffmpeg_runner.dart';
import 'auto_sync_service.dart';

/// Runs the AI lyric sync in the background, so people can keep setting up
/// their video (or leave the app) instead of watching a progress screen.
///
/// The Lyric video tile listens to this: it shows the progress, and when
/// the AI is done the timings are put on the video automatically. If the
/// AI struggled, the result waits here so the user can fix it.
class LyricsSyncJob extends ChangeNotifier {
  LyricsSyncJob._();
  static final instance = LyricsSyncJob._();

  AutoSyncService? _service;

  /// Which song and lyrics are being synced.
  String? audioPath;
  String text = '';
  List<String> lines = const [];

  bool running = false;
  AutoSyncStage stage = AutoSyncStage.preparingAudio;
  double? fraction;

  /// Finished: the timed lines (null while running / after failure).
  List<LyricLine>? timed;

  /// Finished: the AI's raw result (for "check guesses").
  AlignResult? result;

  /// Failed: why, in plain words.
  String? error;

  /// Facts about the last sync, for "Copy AI report".
  String report = '';

  /// True when finished but the AI caught under 60% of the lines.
  bool get struggled => result != null && result!.quality < 0.6;

  /// Short status for the app, e.g. "Listening to your song · 45%".
  String get status {
    final pct = fraction == null ? '' : ' · ${(fraction! * 100).round()}%';
    return switch (stage) {
          AutoSyncStage.downloadingModel => 'Downloading the lyrics AI (one time)',
          AutoSyncStage.preparingAudio => 'Getting your song ready',
          AutoSyncStage.listening => 'AI is listening to your song',
          AutoSyncStage.matching => 'Matching your lyrics',
        } +
        pct;
  }

  /// Starts syncing (replaces any sync already running).
  Future<void> start({required String audioPath, required String text}) async {
    cancel();
    final service = AutoSyncService();
    _service = service;
    this.audioPath = audioPath;
    this.text = text;
    lines = lyricLinesFrom(text);
    running = true;
    stage = AutoSyncStage.preparingAudio;
    fraction = null;
    timed = null;
    result = null;
    error = null;
    notifyListeners();

    await BackgroundRender.start(title: 'Syncing your lyrics');
    var ok = false, cancelled = false;
    try {
      final r = await service.run(
        audioPath: audioPath,
        lines: lines,
        onProgress: (s, f) {
          if (_service != service) return;
          stage = s;
          fraction = f;
          BackgroundRender.progress(f ?? 0, status);
          notifyListeners();
        },
      );
      if (_service != service) return; // replaced by a newer sync
      final end = await FfmpegRunner.durationSeconds(audioPath) ?? (r.starts.isEmpty ? 0 : r.starts.last + 5);
      final offsets = [
        for (var i = 0; i < lines.length; i++)
          i < r.wordTimes.length ? [for (final t in r.wordTimes[i]) t == null ? null : t - r.starts[i]] : null,
      ];
      result = r;
      timed = timeLines(lines, r.starts, lastEnd: end, wordOffsets: offsets);
      ok = r.quality >= 0.6;
    } on AutoSyncCancelled {
      cancelled = true;
    } on AutoSyncFailed catch (e) {
      if (_service == service) error = e.message;
    } catch (_) {
      // Never show raw technical errors (they can be long web addresses).
      if (_service == service) error = 'Something went wrong while syncing. Try again, or sync by tapping.';
    } finally {
      if (_service == service) {
        report = service.report;
        running = false;
        _service = null;
        notifyListeners();
        BackgroundRender.finish(
          ok: ok,
          cancelled: cancelled,
          okTitle: 'Your lyrics are synced 🎤',
          okText: 'Tap to carry on with your video',
          failTitle: 'Your lyrics need a quick fix',
          failText: 'Tap to open the app and check them',
        ).ignore();
      }
    }
  }

  /// Stops a running sync and forgets any result.
  void cancel() {
    _service?.cancel();
    _service = null;
    if (running) {
      running = false;
      BackgroundRender.finish(ok: false, cancelled: true).ignore();
      notifyListeners();
    }
  }

  /// Clears a finished result once it's been used.
  void clear() {
    timed = null;
    result = null;
    error = null;
    notifyListeners();
  }
}
