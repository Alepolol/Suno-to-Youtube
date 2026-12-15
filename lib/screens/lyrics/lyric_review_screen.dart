import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import '../../theme/brand.dart';
import '../../utils/lyric_text.dart';
import '../../widgets/gradient_button.dart';

/// Every line with its start time. ▶ plays that line, −/+ nudge it by
/// a quarter second. Lines the AI guessed are marked "check".
class LyricReviewScreen extends StatefulWidget {
  const LyricReviewScreen({
    super.key,
    required this.audioPath,
    required this.lines,
    required this.starts,
    required this.guessed,
    this.wordOffsets,
  });

  final String audioPath;
  final List<String> lines;
  final List<double> starts;
  final List<bool> guessed;

  /// Per line, when each word is sung (seconds after the line's start).
  /// Carried through untouched: nudging a line moves its words with it.
  final List<List<double?>?>? wordOffsets;

  static Future<List<LyricLine>?> open(
    BuildContext context, {
    required String audioPath,
    required List<String> lines,
    required List<double> starts,
    List<bool>? guessed,
    List<List<double?>?>? wordOffsets,
  }) {
    return Navigator.of(context).push(MaterialPageRoute<List<LyricLine>>(
      builder: (_) => LyricReviewScreen(
        audioPath: audioPath,
        lines: lines,
        starts: starts,
        guessed: guessed ?? List.filled(lines.length, false),
        wordOffsets: wordOffsets,
      ),
    ));
  }

  @override
  State<LyricReviewScreen> createState() => _LyricReviewScreenState();
}

class _LyricReviewScreenState extends State<LyricReviewScreen> {
  static const _step = 0.25;

  final _player = AudioPlayer();
  late final List<double> _starts = [...widget.starts];
  late final List<bool> _check = [...widget.guessed];
  StreamSubscription<Duration>? _posSub;
  int? _playing;
  double? _stopAt;
  double _songEnd = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await _player.setFilePath(widget.audioPath);
    _songEnd = (d?.inMilliseconds ?? 0) / 1000.0;
    // Stop at the end of the line being previewed.
    _posSub = _player.positionStream.listen((p) {
      final stop = _stopAt;
      if (stop != null && p.inMilliseconds / 1000.0 >= stop) {
        _player.pause();
        _stopAt = null;
        if (mounted) setState(() => _playing = null);
      }
    });
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  double _endOf(int i) => i + 1 < _starts.length ? _starts[i + 1] : (_songEnd > 0 ? _songEnd : _starts[i] + 5);

  Future<void> _play(int i) async {
    if (_playing == i) {
      await _player.pause();
      setState(() => _playing = null);
      return;
    }
    // Start a moment early so you can hear the line come in.
    final from = (_starts[i] - 0.5).clamp(0.0, double.infinity);
    _stopAt = _endOf(i);
    setState(() {
      _playing = i;
      _check[i] = false; // you've listened to it
    });
    await _player.seek(Duration(milliseconds: (from * 1000).round()));
    _player.play();
  }

  void _nudge(int i, double by) {
    final lo = i > 0 ? _starts[i - 1] + 0.1 : 0.0;
    final hi = i + 1 < _starts.length ? _starts[i + 1] - 0.1 : double.infinity;
    setState(() {
      _starts[i] = (_starts[i] + by).clamp(lo, hi);
      _check[i] = false;
    });
  }

  bool _closing = false;

  void _save() {
    // A quick double tap on Save would close this screen AND the one behind it.
    if (_closing) return;
    _closing = true;
    final end = _songEnd > 0 ? _songEnd : _starts.last + 5;
    Navigator.pop(context, timeLines(widget.lines, _starts, lastEnd: end, wordOffsets: widget.wordOffsets));
  }

  String _fmt(double s) {
    final m = s ~/ 60;
    final sec = (s - m * 60).toStringAsFixed(1).padLeft(4, '0');
    return '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final toCheck = _check.where((c) => c).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Check timings')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                toCheck == 0
                    ? 'Tap ▶ to hear any line. Use − / + if a line shows too early or late.'
                    : '$toCheck line${toCheck == 1 ? '' : 's'} marked "check": the AI guessed these. Tap ▶ to listen.',
                style: const TextStyle(color: Brand.muted),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: widget.lines.length,
                separatorBuilder: (_, _) => const Divider(height: 1, color: Brand.cardBorder),
                itemBuilder: (context, i) => _row(i),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: GradientButton(label: 'Use these timings', icon: Icons.check_rounded, onPressed: _save),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(int i) {
    final playing = _playing == i;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _play(i),
            icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                color: Brand.sunoOrange, size: 32),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(_fmt(_starts[i]),
                        style: const TextStyle(color: Brand.muted, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()])),
                    if (_check[i]) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(color: Brand.youtubeRed, borderRadius: BorderRadius.circular(6)),
                        child: const Text('check', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                Text(widget.lines[i], maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          IconButton(onPressed: () => _nudge(i, -_step), icon: const Icon(Icons.remove_rounded), tooltip: 'Earlier'),
          IconButton(onPressed: () => _nudge(i, _step), icon: const Icon(Icons.add_rounded), tooltip: 'Later'),
        ],
      ),
    );
  }
}
