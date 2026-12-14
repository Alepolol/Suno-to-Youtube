import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import '../../theme/brand.dart';
import '../../utils/lyric_text.dart';
import '../../widgets/gradient_button.dart';
import 'auto_sync_screen.dart';
import 'lyric_review_screen.dart';
import 'lyric_sync_screen.dart';

/// What the lyrics screens hand back to the app.
class LyricsResult {
  const LyricsResult(this.text, this.lines);
  final String text;
  final List<LyricLine> lines;
}

/// Paste lyrics, then go sync them to the song.
class LyricsScreen extends StatefulWidget {
  const LyricsScreen({super.key, required this.audioPath, required this.initialText, required this.synced});

  final String audioPath;
  final String initialText;

  /// Lines already synced earlier (to show the count / allow clearing).
  final List<LyricLine> synced;

  static Future<LyricsResult?> open(
    BuildContext context, {
    required String audioPath,
    required String text,
    required List<LyricLine> synced,
  }) {
    return Navigator.of(context).push(MaterialPageRoute<LyricsResult>(
      builder: (_) => LyricsScreen(audioPath: audioPath, initialText: text, synced: synced),
    ));
  }

  @override
  State<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends State<LyricsScreen> {
  late final _text = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<String> get _lines => lyricLinesFrom(_text.text);

  /// Manual: tap along while the song plays.
  Future<void> _tapSync() async {
    final lines = _lines;
    if (lines.isEmpty) return;
    FocusScope.of(context).unfocus();
    final timed = await LyricSyncScreen.open(context, audioPath: widget.audioPath, lines: lines);
    if (timed != null) _done(timed);
  }

  /// AI: listens to the song and times every line, then you check them.
  Future<void> _autoSync() async {
    final lines = _lines;
    if (lines.isEmpty) return;
    FocusScope.of(context).unfocus();
    final result = await AutoSyncScreen.open(context, audioPath: widget.audioPath, lines: lines);
    if (result == null || !mounted) return;

    // If the AI heard too little, say so and offer tapping instead.
    if (result.quality < 0.6) {
      final useTap = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('The AI struggled with this song'),
          content: Text('It only caught ${result.matchedLines} of ${lines.length} lines clearly. '
              'You can check its guesses, or time the lyrics by tapping.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Check guesses')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Tap instead')),
          ],
        ),
      );
      if (useTap == true) return _tapSync();
      if (useTap == null || !mounted) return;
    }
    if (!mounted) return;
    // Word times relative to each line's start (null = word not heard).
    final wordOffsets = [
      for (var i = 0; i < lines.length; i++)
        i < result.wordTimes.length
            ? [for (final t in result.wordTimes[i]) t == null ? null : t - result.starts[i]]
            : null,
    ];
    final timed = await LyricReviewScreen.open(context,
        audioPath: widget.audioPath,
        lines: lines,
        starts: result.starts,
        guessed: result.guessed,
        wordOffsets: wordOffsets);
    if (timed != null) _done(timed);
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

  void _clear() => Navigator.pop(context, const LyricsResult('', []));

  @override
  Widget build(BuildContext context) {
    final count = _lines.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lyrics'),
        actions: [
          if (widget.synced.isNotEmpty)
            TextButton(onPressed: _clear, child: const Text('Remove lyrics')),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Paste your lyrics. Tags like [Verse 1] and notes like (softly) are removed automatically.',
                style: TextStyle(color: Brand.muted),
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
              GradientButton(
                label: widget.synced.isEmpty ? 'Auto-sync with AI' : 'Auto-sync again',
                icon: Icons.auto_awesome_rounded,
                onPressed: count > 0 ? _autoSync : null,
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
}
