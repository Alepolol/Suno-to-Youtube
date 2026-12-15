import 'dart:async';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/lyric_line.dart';
import '../../theme/brand.dart';
import '../../utils/lyric_text.dart';
import '../../widgets/gradient_button.dart';

/// Tap-to-sync: the song plays, and you tap the big button the moment
/// each line starts being sung. Undo steps back one line and rewinds a bit.
class LyricSyncScreen extends StatefulWidget {
  const LyricSyncScreen({super.key, required this.audioPath, required this.lines});

  final String audioPath;
  final List<String> lines;

  static Future<List<LyricLine>?> open(
    BuildContext context, {
    required String audioPath,
    required List<String> lines,
  }) {
    return Navigator.of(context).push(MaterialPageRoute<List<LyricLine>>(
      builder: (_) => LyricSyncScreen(audioPath: audioPath, lines: lines),
    ));
  }

  @override
  State<LyricSyncScreen> createState() => _LyricSyncScreenState();
}

class _LyricSyncScreenState extends State<LyricSyncScreen> {
  final _player = AudioPlayer();
  final _starts = <double>[];
  StreamSubscription<PlayerState>? _stateSub;

  bool _ready = false;
  bool _started = false;

  /// True once we've started closing. The song ending and a tap on Done
  /// can both try to close the screen at the same moment; closing twice
  /// also closed the screens behind it and left the app on a blank page.
  bool _closing = false;
  String? _error;

  /// Index of the line waiting for its tap.
  int get _next => _starts.length;
  bool get _allTapped => _next >= widget.lines.length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _player.setFilePath(widget.audioPath);
      _stateSub = _player.playerStateStream.listen((s) {
        // Song finished: if every line is tapped, wrap up automatically.
        if (s.processingState == ProcessingState.completed && _allTapped) _finish();
        if (mounted) setState(() {});
      });
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not play this song: $e');
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  double get _now => _player.position.inMilliseconds / 1000.0;

  void _start() {
    setState(() => _started = true);
    _player.seek(Duration.zero);
    _player.play();
  }

  void _tap() {
    if (_allTapped) return;
    HapticFeedback.selectionClick();
    setState(() => _starts.add(_now));
  }

  void _undo() {
    if (_starts.isEmpty) return;
    final last = _starts.removeLast();
    // Rewind to 3 seconds before the undone line so you can tap it again.
    final back = (last - 3).clamp(0, double.infinity);
    _player.seek(Duration(milliseconds: (back * 1000).round()));
    setState(() {});
  }

  void _restart() {
    setState(_starts.clear);
    _player.seek(Duration.zero);
    _player.play();
  }

  void _togglePause() => _player.playing ? _player.pause() : _player.play();

  /// Last line ends now (or at the song's end if it already finished).
  void _finish() {
    if (!mounted || _closing) return;
    _closing = true;
    _stateSub?.cancel();
    final songEnd = (_player.duration?.inMilliseconds ?? 0) / 1000.0;
    final lastEnd = _player.processingState == ProcessingState.completed ? songEnd : _now;
    final timed = timeLines(widget.lines, _starts, lastEnd: lastEnd);
    _player.stop();
    Navigator.pop(context, timed);
  }

  String? _line(int i) => i >= 0 && i < widget.lines.length ? widget.lines[i] : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Sync lyrics  ${_starts.length}/${widget.lines.length}'),
        actions: [
          if (_started) IconButton(onPressed: _restart, icon: const Icon(Icons.restart_alt_rounded), tooltip: 'Start over'),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: _error != null
              ? Center(child: Text(_error!, textAlign: TextAlign.center))
              : !_started
                  ? _intro()
                  : _syncing(),
        ),
      ),
    );
  }

  Widget _intro() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.touch_app_rounded, size: 64, color: Brand.sunoOrange),
        const SizedBox(height: 16),
        const Text(
          'Your song will play.\nTap the big button the moment each line starts.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, height: 1.4),
        ),
        const SizedBox(height: 8),
        const Text(
          'Made a mistake? Undo rewinds a few seconds so you can tap again.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted),
        ),
        const SizedBox(height: 32),
        GradientButton(
          label: _ready ? 'Play and start' : 'Loading song...',
          icon: Icons.play_arrow_rounded,
          onPressed: _ready ? _start : null,
        ),
      ],
    );
  }

  Widget _syncing() {
    final prev = _line(_next - 1);
    final cur = _line(_next);
    final after = _line(_next + 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (context, snap) {
            final pos = snap.data ?? Duration.zero;
            final total = _player.duration ?? Duration.zero;
            final v = total.inMilliseconds == 0 ? 0.0 : pos.inMilliseconds / total.inMilliseconds;
            return LinearProgressIndicator(value: v.clamp(0.0, 1.0), color: Brand.sunoOrange);
          },
        ),
        const SizedBox(height: 24),
        if (prev != null)
          Text(prev, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 15)),
        const Spacer(),
        Text(
          _allTapped ? 'All lines tapped' : 'TAP WHEN THIS STARTS',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Brand.sunoOrange, fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          cur ?? 'Tap Done when the last line finishes.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.25),
        ),
        const SizedBox(height: 12),
        if (after != null)
          Text(after, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 15)),
        const Spacer(),
        if (!_allTapped)
          SizedBox(
            height: 120,
            child: GradientButton(label: 'TAP', icon: Icons.touch_app_rounded, onPressed: _tap),
          )
        else
          GradientButton(label: 'Done', icon: Icons.check_rounded, onPressed: _finish),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: _starts.isEmpty ? null : _undo,
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Undo'),
              ),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: _togglePause,
                icon: Icon(_player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                label: Text(_player.playing ? 'Pause' : 'Play'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
