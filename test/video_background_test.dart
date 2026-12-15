import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/models/video_draft.dart';
import 'package:suno_to_youtube/services/picker_service.dart';
import 'package:suno_to_youtube/services/render/hdr_lut.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';
import 'package:suno_to_youtube/services/render/video_frame_filter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  test('clip list repeats until the song is covered', () {
    final text = buildClipPlaylist([('a.mp4', 6), ('b.mp4', 5)], songSeconds: 30);
    final files = text.trim().split('\n');
    // 6+5 = 11s per round, 3 rounds = 33s >= 31s.
    expect(files.length, 6);
    expect(files.first, "file 'a.mp4'");
    expect(files[1], "file 'b.mp4'");
  });

  test('blur fill blurs a quarter-size copy', () {
    final f = buildVideoFrameFilter(width: 1080, height: 1920, fit: FitStyle.blur, fps: 30);
    expect(f, startsWith('[0:v]fps=30'));
    expect(f, contains('scale=270:480'));
    expect(f, endsWith('[p0]'));
  });

  test('HDR detection and colour fix', () {
    expect(hdrKindOf('smpte2084'), HdrKind.pq);
    expect(hdrKindOf('arib-std-b67'), HdrKind.hlg);
    expect(hdrKindOf('bt709'), isNull);
    // Black stays black.
    final black = hdrToSdr(HdrKind.pq, 0, 0, 0);
    expect(black.$1, closeTo(0, 0.001));
    // PQ paper white (203 nits, signal ~0.58) comes out bright but not clipped.
    final white = hdrToSdr(HdrKind.pq, 0.5807, 0.5807, 0.5807);
    expect(white.$1, inInclusiveRange(0.85, 1.0));
    expect(buildHdrCube(HdrKind.hlg, size: 3).split('\n').where((l) => l.contains(' ')).length, greaterThanOrEqualTo(27));
  });

  test('video cover: clips go to the job, zoom is off, photos do not mix', () {
    final d = VideoDraft();
    d.audio = const PickedFile(path: 's.mp3', name: 's.mp3');
    d.setZoom(true);
    d.setCover(const PickedFile(path: 'v1.mp4', name: 'v1.mp4', previewPath: 'v1.png'));
    d.addPhoto(const PickedFile(path: 'p.jpg', name: 'p.jpg')); // ignored
    d.addPhoto(const PickedFile(path: 'v2.mov', name: 'v2.mov', previewPath: 'v2.png'));
    final pro = d.toJob(isPro: true);
    expect(pro.backgroundVideos, ['v1.mp4', 'v2.mov']);
    expect(pro.imagePaths, ['v1.png']);
    expect(pro.zoom, isFalse);
    expect(pro.usesPro, isTrue);
    expect(pro.fps, 30);
    // Free and plain: the video's still frame instead.
    final plain = d.toJob(isPro: false);
    expect(plain.hasVideo, isFalse);
    expect(plain.imagePaths, ['v1.png']);
    // Switching to a photo drops the clips.
    d.setCover(const PickedFile(path: 'p.jpg', name: 'p.jpg'));
    expect(d.images.length, 1);
  });
}
