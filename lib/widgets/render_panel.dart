import 'package:material_ui/material_ui.dart';

/// The bottom part of the screen: the Make video button, the progress bar
/// while it works, and the Share button when it's done.
class RenderPanel extends StatelessWidget {
  const RenderPanel({
    super.key,
    required this.canRender,
    required this.rendering,
    required this.progress,
    required this.videoReady,
    required this.onRender,
    required this.onCancel,
    required this.onShare,
  });

  final bool canRender;
  final bool rendering;
  final double progress;
  final bool videoReady;
  final VoidCallback onRender;
  final VoidCallback onCancel;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    if (rendering) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: progress > 0 ? progress : null),
          const SizedBox(height: 8),
          Text(
            'Making your video... ${(progress * 100).round()}%',
            textAlign: TextAlign.center,
          ),
          TextButton(onPressed: onCancel, child: const Text('Cancel')),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: canRender ? onRender : null,
          icon: const Icon(Icons.movie_creation_outlined),
          label: Text(videoReady ? 'Make it again' : 'Make video'),
        ),
        if (videoReady) ...[
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: onShare,
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Share to YouTube'),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pick YouTube in the share menu.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ],
    );
  }
}
