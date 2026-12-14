import 'package:material_ui/material_ui.dart';

import '../../services/lyrics/auto_sync_service.dart';
import '../../theme/brand.dart';
import '../../utils/lyric_align.dart';
import '../../widgets/gradient_button.dart';

/// Shows progress while the AI times the lyrics. Pops with the result,
/// or with null if cancelled / failed (the lyrics screen then offers tap mode).
class AutoSyncScreen extends StatefulWidget {
  const AutoSyncScreen({super.key, required this.audioPath, required this.lines});

  final String audioPath;
  final List<String> lines;

  static Future<AlignResult?> open(BuildContext context,
      {required String audioPath, required List<String> lines}) {
    return Navigator.of(context).push(MaterialPageRoute<AlignResult>(
      builder: (_) => AutoSyncScreen(audioPath: audioPath, lines: lines),
    ));
  }

  @override
  State<AutoSyncScreen> createState() => _AutoSyncScreenState();
}

class _AutoSyncScreenState extends State<AutoSyncScreen> {
  final _service = AutoSyncService();
  AutoSyncStage _stage = AutoSyncStage.preparingAudio;
  double? _fraction;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    try {
      final result = await _service.run(
        audioPath: widget.audioPath,
        lines: widget.lines,
        onProgress: (stage, f) {
          if (!mounted) return;
          setState(() {
            _stage = stage;
            _fraction = f;
          });
        },
      );
      if (mounted) Navigator.pop(context, result);
    } on AutoSyncCancelled {
      // closed by the user; nothing to show
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _cancel() {
    _service.cancel();
    Navigator.pop(context);
  }

  String get _title => switch (_stage) {
        AutoSyncStage.downloadingModel => 'Downloading the lyrics AI',
        AutoSyncStage.preparingAudio => 'Getting your song ready',
        AutoSyncStage.listening => 'Listening to your song',
        AutoSyncStage.matching => 'Matching your lyrics',
      };

  String get _hint => switch (_stage) {
        AutoSyncStage.downloadingModel => 'One time only, about 75 MB. Wi-Fi recommended.',
        AutoSyncStage.listening => 'Usually under a minute. Your song stays on your phone.',
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: Brand.backgroundGlow),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _error != null ? _failed() : _working(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _working() {
    final pct = _fraction == null ? null : (_fraction! * 100).round();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.auto_awesome_rounded, size: 56, color: Brand.sunoOrange),
        const SizedBox(height: 20),
        Text(_title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(_hint, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
        const SizedBox(height: 28),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: _fraction, minHeight: 8, color: Brand.sunoOrange),
        ),
        if (pct != null) ...[
          const SizedBox(height: 8),
          Text('$pct%', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 32),
        TextButton(onPressed: _cancel, child: const Text('Cancel')),
      ],
    );
  }

  Widget _failed() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.error_outline_rounded, size: 56, color: Brand.youtubeRed),
        const SizedBox(height: 16),
        const Text('Auto-sync didn\'t work this time',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
        const SizedBox(height: 24),
        GradientButton(label: 'Back', icon: Icons.arrow_back_rounded, onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}
