import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../models/render_job.dart';
import '../../services/video_maker.dart';
import '../../theme/brand.dart';

/// Makes a real 10-second clip with the chosen style and plays it, so you
/// see exactly what the video will look like before making the whole thing.
class PreviewClipSheet extends StatefulWidget {
  const PreviewClipSheet({super.key, required this.job});
  final RenderJob job;

  static Future<void> open(BuildContext context, RenderJob job) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Brand.black,
    builder: (_) => PreviewClipSheet(job: job),
  );

  @override
  State<PreviewClipSheet> createState() => _PreviewClipSheetState();
}

class _PreviewClipSheetState extends State<PreviewClipSheet> {
  final _maker = VideoMaker();
  VideoPlayerController? _player;
  double _progress = 0;
  String _stage = 'Starting';
  String? _error;

  @override
  void initState() {
    super.initState();
    _make();
  }

  Future<void> _make() async {
    await WakelockPlus.enable();
    try {
      final path = await _maker.make(
        widget.job,
        onProgress: (p, stage) {
          if (!mounted) return;
          setState(() {
            _progress = p;
            _stage = stage;
          });
        },
      );
      if (!mounted) return;
      final player = VideoPlayerController.file(File(path));
      await player.initialize();
      await player.setLooping(true);
      await player.play();
      if (mounted) {
        setState(() => _player = player);
      } else {
        await player.dispose();
      }
    } on VideoCancelled {
      // Closed before it finished: nothing to do.
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not make the preview. Try again, or try another style.');
    } finally {
      await WakelockPlus.disable();
    }
  }

  @override
  void dispose() {
    if (_player == null) _maker.cancel();
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('10-second preview', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 14),
            if (_error != null)
              Text(_error!, textAlign: TextAlign.center)
            else if (player == null) ...[
              LinearProgressIndicator(value: _progress, color: Brand.sunoOrange),
              const SizedBox(height: 10),
              Text('$_stage... ${(_progress * 100).round()}%'),
            ] else
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
                child: AspectRatio(aspectRatio: player.value.aspectRatio, child: VideoPlayer(player)),
              ),
            const SizedBox(height: 14),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        ),
      ),
    );
  }
}
