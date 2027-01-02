import 'package:material_ui/material_ui.dart';

import '../../services/gallery_service.dart';
import '../../services/my_videos.dart';
import '../../services/share_service.dart';
import '../../services/unseen_video.dart';
import '../../theme/brand.dart';
import '../preview/video_preview_screen.dart';
import 'saved_video_card.dart';

/// Every video you've made, newest first. They stay here until you delete
/// them, even if Android closes the app while you're away.
class MyVideosScreen extends StatefulWidget {
  const MyVideosScreen({super.key, this.load = MyVideos.list});

  /// Where the list comes from (tests pass their own).
  final Future<List<SavedVideo>> Function() load;

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyVideosScreen()));

  @override
  State<MyVideosScreen> createState() => _MyVideosScreenState();
}

class _MyVideosScreenState extends State<MyVideosScreen> {
  List<SavedVideo>? _videos;

  @override
  void initState() {
    super.initState();
    UnseenVideo.clear().ignore(); // they've found it now
    _reload();
  }

  Future<void> _reload() async {
    List<SavedVideo> list;
    try {
      list = await widget.load();
    } catch (_) {
      list = const [];
    }
    if (mounted) setState(() => _videos = list);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  Future<void> _save(SavedVideo v) async {
    final problem = await GalleryService.saveVideo(v.path);
    _toast(problem ?? 'Saved to your Gallery (album "${GalleryService.album}").');
  }

  Future<void> _delete(SavedVideo v) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this video?'),
        content: Text('"${v.title}" will be removed from the app. Copies you saved to your Gallery or '
            'uploaded to YouTube stay where they are.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep it')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (sure != true) return;
    try {
      await MyVideos.delete(v);
    } catch (_) {
      _toast('Couldn\'t delete that video. Try again.');
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final videos = _videos;
    return Scaffold(
      appBar: AppBar(title: const Text('My videos'), backgroundColor: Colors.transparent),
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Brand.backgroundGlow),
        child: videos == null
            ? const Center(child: CircularProgressIndicator())
            : videos.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No videos yet. Every video you make is kept here until you delete it.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Brand.muted, fontSize: 15),
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: videos.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return const Text(
                      'Kept here until you delete them. Save to Gallery for a copy outside the app.',
                      style: TextStyle(color: Brand.muted, fontSize: 13),
                    );
                  }
                  final v = videos[i - 1];
                  return SavedVideoCard(
                    video: v,
                    onWatch: () => VideoPreviewScreen.open(context, v.path),
                    onShare: () => ShareService.shareVideo(v.path, v.title),
                    onSave: () => _save(v),
                    onDelete: () => _delete(v),
                  );
                },
              ),
      ),
    );
  }
}
