import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:ffmpeg_kit_flutter_new_min_gpl/ffprobe_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whisper_cpp_flutter_plus/whisper_cpp_flutter_plus.dart';

import '../../utils/lyric_align.dart';
import '../render/ffmpeg_runner.dart';
import 'embedded_lyrics.dart';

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
    await _noteFile(audioPath);
    _report.writeln('suno lyrics read: $embeddedLyricsDebug');
    try {
      await FfmpegRunner().run([
        // Audio only, no tags or embedded lyrics/subtitles, so the AI gets a
        // plain clean recording whatever the song file carries.
        '-y', '-i', audioPath, '-map', '0:a:0', '-vn', '-sn', '-dn', '-map_metadata', '-1',
        '-ar', '16000', '-ac', '1', '-c:a', 'pcm_s16le', wav.path,
      ]);
    } on VideoCancelled {
      throw const AutoSyncCancelled();
    } on VideoFailed catch (e) {
      final d = e.details;
      _report.writeln('audio convert failed: ${d.length > 800 ? d.substring(d.length - 800) : d}');
      throw const AutoSyncFailed("Couldn't read the audio in this song file. Try exporting it again from Suno.");
    }
    final pcm = await WhisperAudio.readWav(wav);
    _noteAudio(await wav.length(), pcm);
    _checkCancel();

    // 3. Listen. First word by word (best timing). If that hears nothing,
    // try again in the AI's plain mode and split its phrases into words.
    onProgress(AutoSyncStage.listening, 0);
    final language = guessLanguage(lines);
    _report.writeln('language: $language');
    // Run on the phone's main processor. Left on "automatic", some phones
    // run it on the graphics chip, which heard only "[Music]" in testing
    // while the same AI on a normal processor heard every line.
    final engine = await WhisperEngine.load(
      modelPath,
      // DTW = a more precise way to time each word (preset 4 = tiny model).
      config: const WhisperConfig(
        backend: WhisperBackend.cpu,
        useFlashAttention: false,
        useDtw: true,
        dtwModel: _dtwTinyPreset,
      ),
    );
    _report.writeln('engine: cpu, no flash attention, dtw');
    var heard = <HeardWord>[];
    try {
      heard = await _listen(engine, pcm, onProgress, 'word mode',
          TranscribeOptions(
            language: language,
            maxSegmentLength: 1,
            splitOnWord: true,
            tokenTimestamps: true,
            noContext: true, // stops the AI getting stuck repeating a word
          ));
      if (heard.length < 15) {
        // Plain mode, and tell the AI not to write "[Music]".
        heard = await _listen(engine, pcm, onProgress, 'plain mode',
            TranscribeOptions(
              language: language,
              tokenTimestamps: false,
              noContext: true,
              suppressNonSpeechTokens: true,
            ));
      }
      if (heard.length < 15) {
        // Last try: give the AI a hint with the start of the lyrics.
        final hint = lines.join(' ').split(RegExp(r'\s+')).take(40).join(' ');
        heard = await _listen(engine, pcm, onProgress, 'hint mode',
            TranscribeOptions(
              language: language,
              tokenTimestamps: false,
              suppressNonSpeechTokens: true,
              initialPrompt: hint,
              carryInitialPrompt: true,
            ));
      }
    } on AutoSyncCancelled {
      rethrow;
    } catch (e) {
      if (_cancelled) throw const AutoSyncCancelled();
      _report.writeln('error: $e');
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

  final _report = StringBuffer();

  /// What happened during the last sync, in plain facts (file, audio,
  /// what the AI heard). Shown behind "Copy AI report" when sync fails, so
  /// a problem on someone's phone can be diagnosed from one paste.
  String get report => _report.toString();

  /// One listening pass. Returns the heard words with their times. In plain
  /// mode the AI gives whole phrases; their words get evenly spread times.
  Future<List<HeardWord>> _listen(
    WhisperEngine engine,
    Float32List pcm,
    void Function(AutoSyncStage, double?) onProgress,
    String label,
    TranscribeOptions options,
  ) async {
    final task = engine.transcribe(pcm, options: options);
    _task = task;
    final sub = task.progress.listen((p) => onProgress(AutoSyncStage.listening, p / 100));
    final result = await task.result;
    await sub.cancel();
    _checkCancel();
    final words = <HeardWord>[];
    var dtwUsed = 0;
    for (final seg in result.segments) {
      final text = seg.text.trim();
      if (text.isEmpty || text.startsWith('[') || text.startsWith('(')) continue;
      final parts = text.split(RegExp(r'\s+'));
      final precise = _dtwStart(seg);
      if (precise != null) dtwUsed++;
      if (parts.length == 1) {
        // Word mode: one word per piece. Measured against Suno's exact
        // timing on two songs: DTW times run 0.28 s late and the normal
        // ones 0.1 s early, so both are corrected.
        final t = precise != null ? precise - 0.28 : seg.start.inMilliseconds / 1000.0 + 0.1;
        words.add(HeardWord(parts.first, math.max(0, t)));
        continue;
      }
      final from = precise != null ? math.max(0.0, precise - 0.28) : seg.start.inMilliseconds / 1000.0;
      final to = seg.end.inMilliseconds / 1000.0;
      // A phrase's time span often includes the music before it (the first
      // one usually "starts" at 0:00). Singing runs at roughly 0.45 s a
      // word, so pack the words toward the end of the span.
      final span = math.min(to - from, parts.length * 0.45);
      final start = to - span;
      for (var k = 0; k < parts.length; k++) {
        words.add(HeardWord(parts[k], start + span * k / parts.length));
      }
    }
    final sample = result.segments.take(8).map((x) => x.text.trim()).join(' | ');
    _report.writeln('$label: ${result.segments.length} segments, ${words.length} words '
        '($dtwUsed with precise timing). First: $sample');
    return words;
  }

  /// whisper.cpp's word-timing preset for the tiny model.
  static const _dtwTinyPreset = 4;

  /// The precise (DTW) start time of a piece's first real word, if any.
  static double? _dtwStart(WhisperSegment seg) {
    for (final t in seg.tokens) {
      final text = t.text.trim();
      if (text.isEmpty || text.startsWith('[')) continue;
      final ms = t.dtwTimestamp.inMilliseconds;
      return ms >= 0 ? ms / 1000.0 : null;
    }
    return null;
  }

  /// Notes what the song file contains (for the report).
  Future<void> _noteFile(String path) async {
    _report.clear();
    try {
      final info = (await FFprobeKit.getMediaInformation(path)).getMediaInformation();
      final streams = [for (final st in info?.getStreams() ?? const []) '${st.getType()}:${st.getCodec()}'];
      _report
        ..writeln('file: ${path.split('/').last} (${await File(path).length()} bytes)')
        ..writeln('format: ${info?.getFormat()} ${info?.getDuration()}s, streams: ${streams.join(', ')}')
        ..writeln('tags: ${(info?.getTags() ?? const {}).keys.join(', ')}');
    } catch (e) {
      _report.writeln('file info error: $e');
    }
  }

  /// Notes whether real sound reached the AI (for the report).
  void _noteAudio(int bytes, Float32List pcm) {
    var peak = 0.0, sum = 0.0;
    for (final v in pcm) {
      final a = v.abs();
      if (a > peak) peak = a;
      sum += v * v;
    }
    final rms = pcm.isEmpty ? 0 : math.sqrt(sum / pcm.length);
    _report.writeln('audio for AI: $bytes bytes, ${(pcm.length / 16000).toStringAsFixed(1)}s, '
        'peak ${peak.toStringAsFixed(3)}, rms ${rms.toStringAsFixed(4)}');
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
