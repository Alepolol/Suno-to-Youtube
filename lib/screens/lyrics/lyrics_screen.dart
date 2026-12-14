import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import '../../services/lyrics/embedded_lyrics.dart';
import '../../services/lyrics/lyrics_sync_job.dart';
import '../../theme/brand.dart';
import '../../utils/lyric_text.dart';
import '../../widgets/gradient_button.dart';
import 'lyric_review_screen.dart';
import 'lyric_sync_screen.dart';

/// What the lyrics screens hand back to the app.
class LyricsResult {
  const LyricsResult(this.text, this.lines, {this.syncing = false});
  final String text;
  final List<LyricLine> lines;

  /// The AI is syncing in the background; the lines arrive later.
  final bool syncing;
}

/// Paste lyrics (or use the ones inside the Suno file), then sync them.
///
/// Three ways to sync, best first:
/// 1. Suno's own timing, if the song file has it: instant and exact.
/// 2. AI: runs in the background, so you go straight back to the app.
/// 3. Tapping along by hand.
class LyricsScreen extends StatefulWidget {
  const LyricsScreen({
    super.key,
    required this.audioPath,
    required this.initialText,
    required this.synced,
    this.embedded,
  });

  final String audioPath;
  final String initialText;

  /// Lines already synced earlier (to show the count / allow clearing).
  final List<LyricLine> synced;

  /// Lyrics Suno put inside the song file, if any.
  final EmbeddedLyrics? embedded;

  static Future<LyricsResult?> open(
    BuildContext context, {
    required String audioPath,
    required String text,
    required List<LyricLine> synced,
    EmbeddedLyrics? embedded,
  }) {
    return Navigator.of(context).push(MaterialPageRoute<LyricsResult>(
      builder: (_) => LyricsScreen(audioPath: audioPath, initialText: text, synced: synced, embedded: embedded),
    ));
  }

  @override
  State<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends State<LyricsScreen> {
  late final _text = TextEditingController(
    text: widget.initialText.trim().isNotEmpty ? widget.initialText : (widget.embedded?.text ?? ''),
  );
  final _job = LyricsSyncJob.instance;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<String> get _lines => lyricLinesFrom(_text.text);

  /// Suno's timing can be used only if the lyrics weren't edited.
  List<LyricLine>? get _sunoTiming {
    final timed = widget.embedded?.timed;
    if (timed == null) return null;
    final now = _lines;
    if (now.length != timed.length) return null;
    for (var i = 0; i < now.length; i++) {
      if (now[i] != timed[i].text) return null;
    }
    return timed;
  }

  /// This song's AI result that needs fixing (struggled or failed).
  bool get _aiNeedsHelp =>
      !_job.running && _job.audioPath == widget.audioPath && (_job.struggled || _job.error != null);

  void _useSuno() => _done(_sunoTiming!);

  /// AI: starts in the background and goes straight back to the app.
  void _autoSync() {
    if (_lines.isEmpty) return;
    FocusScope.of(context).unfocus();
    _job.start(audioPath: widget.audioPath, text: _text.text);
    Navigator.pop(context, LyricsResult(_text.text, const [], syncing: true));
  }

  /// Manual: tap along while the song plays.
  Future<void> _tapSync() async {
    final lines = _lines;
    if (lines.isEmpty) return;
    FocusScope.of(context).unfocus();
    final timed = await LyricSyncScreen.open(context, audioPath: widget.audioPath, lines: lines);
    if (timed != null) _done(timed);
  }

  /// Fix the AI's guesses line by line.
  Future<void> _checkGuesses() async {
    final r = _job.result;
    if (r == null) return;
    final timed = await LyricReviewScreen.open(context,
        audioPath: widget.audioPath,
        lines: _job.lines,
        starts: r.starts,
        guessed: r.guessed,
        wordOffsets: [for (final l in _job.timed ?? const <LyricLine>[]) l.words]);
    if (timed != null) {
      _job.clear();
      _done(timed);
    }
  }

  /// Re-open the review list for lyrics that were already timed.
  Future<void> _review() async {
    final synced = widget.synced;
    final timed = await LyricReviewScreen.open(context,
        audioPath: widget.audioPath,
        lines: [for (final l in synced) l.text],
        starts: [for (final l in synced) l.start],
        wordOffsets: [for (final l in synced) l.words]);
    if (timed != null) _done(timed);
  }

  void _done(List<LyricLine> timed) {
    if (mounted) Navigator.pop(context, LyricsResult(_text.text, timed));
  }

  void _clear() {
    _job.cancel();
    _job.clear();
    Navigator.pop(context, const LyricsResult('', []));
  }

  @override
  Widget build(BuildContext context) {
    final count = _lines.length;
    final suno = _sunoTiming;
    final fromFile = widget.embedded != null && widget.initialText.trim().isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lyrics'),
        actions: [
          if (widget.synced.isNotEmpty || _job.running)
            TextButton(onPressed: _clear, child: const Text('Remove lyrics')),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_aiNeedsHelp) _helpBanner(),
              Text(
                fromFile
                    ? '✨ Found the lyrics inside your Suno song. Edit them if you like.'
                    : 'Paste your lyrics. Tags like [Verse 1] and notes like (softly) are removed automatically.',
                style: TextStyle(color: fromFile ? Brand.sunoOrange : Brand.muted),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TextField(
                  controller: _text,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(hintText: '[Verse 1]\nFirst line...\nSecond line...'),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$count lines will show on screen',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Brand.muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              if (suno != null) ...[
                GradientButton(
                  label: "Use Suno's timing · instant",
                  icon: Icons.bolt_rounded,
                  onPressed: _useSuno,
                ),
                TextButton.icon(
                  onPressed: count > 0 ? _autoSync : null,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Or AI sync (word by word)'),
                ),
              ] else
                GradientButton(
                  label: widget.synced.isEmpty ? 'Auto-sync with AI' : 'Auto-sync again',
                  icon: Icons.auto_awesome_rounded,
                  onPressed: count > 0 ? _autoSync : null,
                ),
              if (suno == null)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Runs in the background. Carry on setting up your video.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Brand.muted, fontSize: 12),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: count > 0 ? _tapSync : null,
                      icon: const Icon(Icons.touch_app_rounded),
                      label: const Text('Sync by tapping'),
                    ),
                  ),
                  if (widget.synced.isNotEmpty)
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _review,
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Check timings'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shown when the AI couldn't sync this song well.
  Widget _helpBanner() {
    final r = _job.result;
    final msg = _job.error ??
        'The AI only caught ${r?.matchedLines ?? 0} of ${_job.lines.length} lines clearly. '
            'Check its guesses, or sync by tapping.';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Brand.youtubeRed.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('The AI struggled with this song', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(msg, style: const TextStyle(color: Brand.muted, fontSize: 13)),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_job.report.isNotEmpty)
                TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: 'Suno to YouTube AI report\n${_job.report}'));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('AI report copied. Send it to the developer.')),
                    );
                  },
                  child: const Text('Copy AI report'),
                ),
              if (r != null) TextButton(onPressed: _checkGuesses, child: const Text('Check guesses')),
            ],
          ),
        ],
      ),
    );
  }
}
