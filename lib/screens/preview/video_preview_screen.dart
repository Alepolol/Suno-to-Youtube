import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../theme/brand.dart';

/// Plays the finished video full screen so you can watch it before
/// uploading. Tap the video to pause or play.
class VideoPreviewScreen extends StatefulWidget {
  const VideoPreviewScreen({super.key, required this.path});

  final String path;

  static Future<void> open(BuildContext context, String path) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VideoPreviewScreen(path: path),
    ));
  }

  @override
  State<VideoPreviewScreen> createState() => _VideoPreviewScreenState();
}

class _VideoPreviewScreenState extends State<VideoPreviewScreen> {
  late final VideoPlayerController _video = VideoPlayerController.file(File(widget.path));
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _video.addListener(_refresh);
    _video.initialize().then((_) => _video.play()).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _video.removeListener(_refresh);
    _video.dispose();
    super.dispose();
  }

  void _toggle() => _video.value.isPlaying ? _video.pause() : _video.play();

  @override
  Widget build(BuildContext context) {
    final v = _video.value;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: const Text('Preview')),
      body: SafeArea(
        child: _failed
            ? const Center(child: Text('Couldn\'t play this video.', style: TextStyle(color: Brand.muted)))
            : !v.isInitialized
                ? const Center(child: CircularProgressIndicator(color: Brand.sunoOrange))
                : Column(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _toggle,
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: v.aspectRatio,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  VideoPlayer(_video),
                                  if (!v.isPlaying)
                                    const Icon(Icons.play_circle_fill_rounded, size: 72, color: Colors.white70),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        child: VideoProgressIndicator(
                          _video,
                          allowScrubbing: true,
                          colors: const VideoProgressColors(
                            playedColor: Brand.sunoOrange,
                            bufferedColor: Brand.cardBorder,
                            backgroundColor: Brand.card,
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
