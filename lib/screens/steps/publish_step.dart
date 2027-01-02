import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../models/frame_options.dart';
import '../../services/usage_limit.dart';
import '../../services/video_maker.dart';
import '../../theme/brand.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/publish/rotating_stage.dart';
import '../../widgets/slide_to_publish.dart';

/// Step 3: summary, make the video, then slide to publish.
class PublishStep extends StatelessWidget {
  const PublishStep({
    super.key,
    required this.title,
    required this.imagePath,
    required this.shape,
    required this.fit,
    required this.rendering,
    required this.progress,
    this.stage = '',
    this.timeLeft,
    required this.videoReady,
    required this.onRender,
    required this.onCancel,
    required this.onPublish,
    required this.onPreview,
    required this.onSave,
    required this.onStartOver,
    required this.onSameLook,
    this.cards = const [],
    required this.remaining,
    this.extrasSummary,
  });

  final String title;
  final String? imagePath;
  final VideoShape shape;
  final FitStyle fit;
  final bool rendering;
  final double progress;

  /// What's happening right now, e.g. "Drawing lyrics 12 of 61".
  final String stage;

  /// "About 2 min left" while rendering, once there's enough to guess from.
  final String? timeLeft;
  final bool videoReady;
  final VoidCallback onRender;
  final VoidCallback onCancel;
  final Future<void> Function() onPublish;

  /// New song, same cover, layout and style.
  final VoidCallback onSameLook;

  /// Shown under the publish slider once the video is ready
  /// (YouTube text, Shorts version).
  final List<Widget> cards;

  /// Watch the finished video before uploading it.
  final VoidCallback onPreview;

  /// Save a copy into the phone's gallery.
  final VoidCallback onSave;
  final VoidCallback onStartOver;

  /// Free videos left today, or null while loading.
  final int? remaining;

  /// e.g. "Sound wave · 3 photos" (Pro extras), shown in the summary card.
  final String? extrasSummary;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Summary(title: title, imagePath: imagePath, shape: shape, fit: fit, extras: extrasSummary),
        const SizedBox(height: 28),
        if (rendering)
          _Progress(progress: progress, stage: stage, timeLeft: timeLeft, onCancel: onCancel)
        else if (videoReady) ...[
          const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Brand.sunoOrange),
              SizedBox(width: 8),
              Text('Video ready', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _SmallButton(icon: Icons.play_arrow_rounded, label: 'Watch', onPressed: onPreview)),
              const SizedBox(width: 10),
              Expanded(child: _SmallButton(icon: Icons.download_rounded, label: 'Save to phone', onPressed: onSave)),
            ],
          ),
          const SizedBox(height: 16),
          SlideToPublish(onSlide: onPublish),
          const SizedBox(height: 10),
          const Text(
            'Pick YouTube in the menu that opens. Every video stays in My videos until you delete it.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Brand.muted, fontSize: 12),
          ),
          for (final card in cards) ...[const SizedBox(height: 16), card],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: onSameLook,
            icon: const Icon(Icons.queue_music_rounded),
            label: const Text('Next song, same look'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Brand.cardBorder),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
          ),
          TextButton(onPressed: onStartOver, child: const Text('Start from scratch')),
        ] else ...[
          GradientButton(
            label: 'Make video',
            icon: Icons.movie_creation_rounded,
            onPressed: onRender,
          ),
          if (remaining != null) ...[
            const SizedBox(height: 10),
            Text(
              '$remaining of ${UsageLimit.freePerDay} free videos left today',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.muted, fontSize: 12),
            ),
          ],
        ],
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.title,
    required this.imagePath,
    required this.shape,
    required this.fit,
    this.extras,
  });

  final String title;
  final String? imagePath;
  final VideoShape shape;
  final FitStyle fit;
  final String? extras;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    final layout = shape == VideoShape.original ? shape.label : '${shape.label} · ${fit.label}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Brand.cardBorder),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 72,
              height: 72,
              child: path == null
                  ? const ColoredBox(color: Brand.cardBorder)
                  : Image.file(File(path), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? 'Untitled' : title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(layout, style: const TextStyle(color: Brand.muted)),
                if (extras != null)
                  Text(extras!, style: const TextStyle(color: Brand.sunoOrange, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.progress, required this.stage, this.timeLeft, required this.onCancel});
  final double progress;
  final String stage;
  final String? timeLeft;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: Brand.cardBorder)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress.clamp(0.02, 1.0),
                    heightFactor: 1,
                    child: const DecoratedBox(decoration: BoxDecoration(gradient: Brand.gradient)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        RotatingStage(
          stage: stage,
          percent: (progress * 100).round(),
          rotate: stage.isEmpty || stage == VideoMaker.mainStage,
        ),
        if (timeLeft != null) ...[
          const SizedBox(height: 4),
          Text(timeLeft!, textAlign: TextAlign.center, style: const TextStyle(color: Brand.sunoOrange, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 6),
        const Text(
          'You can use other apps. We\'ll show the progress in your notifications and tell you when it\'s ready. Just don\'t swipe the app closed.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted, fontSize: 12),
        ),
        TextButton(onPressed: onCancel, child: const Text('Cancel')),
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: Colors.white,
        side: const BorderSide(color: Brand.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
    );
  }
}
