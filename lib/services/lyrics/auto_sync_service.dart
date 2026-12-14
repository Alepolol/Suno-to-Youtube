import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:whisper_cpp_flutter_plus/whisper_cpp_flutter_plus.dart';

import '../../utils/lyric_align.dart';
import '../render/ffmpeg_runner.dart';

/// What the auto-sync is doing right now, for the progress screen.
enum AutoSyncStage { downloadingModel, preparingAudio, listening, matching }

/// Times lyrics automatically using Whisper, a speech-recognition AI that
/// runs on the phone. The song never leaves the phone.
///
/// Steps:
/// 1. Download the "tiny" AI model once (about 75 MB, saved for next time).
/// 2. Convert the song to the plain audio format the AI reads.
/// 3. The AI listens and writes down each word it hears, with its time.
/// 4. Those words are matched to the pasted lyrics (see alignLyrics).
///
/// Tested on two real songs (English and Malay): 60/61 and 43/44 lines.
class AutoSyncService {
  WhisperTask? _task;
  bool _cancelled = false;

  /// True if the AI model is already on the phone (no download needed).
  static Future<bool> modelReady() async {
    final mm = WhisperModelManager();
    try {
      return await mm.findCatalogModel(WhisperModelCatalog.tiny) != null;
    } finally {
      mm.close();
    }
  }

  Future<AlignResult> run({
    required String audioPath,
    required List<String> lines,
    required void Function(AutoSyncStage stage, double? fraction) onProgress,
  }) async {
    _cancelled = false;

    // 1. Model (one-time 75 MB download)
    final modelPath = await _ensureModel(onProgress);
    _checkCancel();

    // 2. Audio: 16 kHz mono WAV, the format the AI expects.
    onProgress(AutoSyncStage.preparingAudio, null);
    final tmp = await getTemporaryDirectory();
    final wav = File('${tmp.path}/autosync.wav');
    await FfmpegRunner().run([
      // Audio only, no tags or embedded lyrics/subtitles, so the AI gets a
      // plain clean recording whatever the song file carries.
      '-y', '-i', audioPath, '-map', '0:a:0', '-vn', '-sn', '-dn', '-map_metadata', '-1',
      '-ar', '16000', '-ac', '1', '-c:a', 'pcm_s16le', wav.path,
    ]);
    final pcm = await WhisperAudio.readWav(wav);
    _checkCancel();

    // 3. Listen. Settings match the tests: one word per segment.
    onProgress(AutoSyncStage.listening, 0);
    final engine = await WhisperEngine.load(modelPath);
    final List<HeardWord> heard;
    try {
      final task = engine.transcribe(
        pcm,
        options: TranscribeOptions(
          language: guessLanguage(lines),
          maxSegmentLength: 1,
          splitOnWord: true,
          tokenTimestamps: true,
          noContext: true, // stops the AI getting stuck repeating a word
        ),
      );
      _task = task;
      final sub = task.progress.listen((p) => onProgress(AutoSyncStage.listening, p / 100));
      final result = await task.result;
      await sub.cancel();
      heard = [
        for (final s in result.segments)
          if (s.text.trim().isNotEmpty && !s.text.trim().startsWith('['))
            HeardWord(s.text, s.start.inMilliseconds / 1000.0),
      ];
    } catch (e) {
      if (_cancelled) throw const AutoSyncCancelled();
      throw const AutoSyncFailed('The AI could not listen to this song. Try again, or sync by tapping.');
    } finally {
      _task = null;
      engine.dispose();
      if (await wav.exists()) await wav.delete();
    }
    _checkCancel();

    // If the AI heard almost nothing, say so plainly (and show what it did
    // hear) instead of returning 53 wild guesses.
    if (heard.length < 15) {
      final sample = heard.take(6).map((h) => h.text.trim()).join(' ');
      throw AutoSyncFailed(
        'The AI only heard ${heard.length} words in this song'
        '${sample.isEmpty ? '' : ' ("$sample")'}. Try "Sync by tapping" instead.',
      );
    }

    // 4. Match
    onProgress(AutoSyncStage.matching, null);
    return alignLyrics(lines, heard);
  }

  /// How many times a broken model download is retried. Each try picks up
  /// where the last one stopped (the library keeps the half-done file).
  static const _downloadTries = 6;

  /// Makes sure the AI model is on the phone, downloading it if needed.
  /// Patchy mobile data often cuts big downloads, so a dropped connection
  /// just waits a moment and resumes instead of failing.
  Future<String> _ensureModel(void Function(AutoSyncStage, double?) onProgress) async {
    for (var attempt = 1;; attempt++) {
      final mm = WhisperModelManager();
      try {
        final found = await mm.findCatalogModel(WhisperModelCatalog.tiny);
        if (found != null) return found.path;
        onProgress(AutoSyncStage.downloadingModel, null);
        await for (final p in mm.downloadCatalogModel(WhisperModelCatalog.tiny)) {
          if (_cancelled) throw const AutoSyncCancelled();
          onProgress(AutoSyncStage.downloadingModel, p.fraction);
        }
        final done = await mm.findCatalogModel(WhisperModelCatalog.tiny);
        if (done != null) return done.path;
      } on AutoSyncCancelled {
        rethrow;
      } catch (_) {
        // Dropped connection, server hiccup, damaged download: try again.
      } finally {
        mm.close();
      }
      if (_cancelled) throw const AutoSyncCancelled();
      if (attempt >= _downloadTries) {
        throw const AutoSyncFailed(
          "Couldn't download the lyrics AI (a one-time 75 MB download). "
          'Check your internet (Wi-Fi works best) and try again. It picks up where it left off.',
        );
      }
      await Future<void>.delayed(Duration(seconds: 2 * attempt));
    }
  }

  void cancel() {
    _cancelled = true;
    _task?.cancel();
  }

  void _checkCancel() {
    if (_cancelled) throw const AutoSyncCancelled();
  }
}

class AutoSyncCancelled implements Exception {
  const AutoSyncCancelled();
}

class AutoSyncFailed implements Exception {
  const AutoSyncFailed(this.message);
  final String message;
  @override
  String toString() => message;
}
