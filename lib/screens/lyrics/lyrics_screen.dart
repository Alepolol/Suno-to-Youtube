import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import '../../theme/brand.dart';
import '../../utils/lyric_text.dart';
import '../../widgets/gradient_button.dart';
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

  Future<void> _sync() async {
    final lines = _lines;
    if (lines.isEmpty) return;
    FocusScope.of(context).unfocus();
    final timed = await LyricSyncScreen.open(context, audioPath: widget.audioPath, lines: lines);
    if (timed != null && mounted) Navigator.pop(context, LyricsResult(_text.text, timed));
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
                'Paste your lyrics. Section tags like [Verse 1] are removed automatically.',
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
                label: widget.synced.isEmpty ? 'Sync to song' : 'Sync again',
                icon: Icons.touch_app_rounded,
                onPressed: count > 0 ? _sync : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
