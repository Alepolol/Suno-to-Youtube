import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/screens/videos/my_videos_screen.dart';
import 'package:suno_to_youtube/services/my_videos.dart';
import 'package:suno_to_youtube/services/unseen_video.dart';
import 'package:suno_to_youtube/theme/brand.dart';
import 'package:suno_to_youtube/utils/video_info.dart';

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp());
  tearDown(() async => dir.delete(recursive: true));

  group('new videos never replace old ones', () {
    test('first one keeps the song name', () {
      expect(freeVideoPath('/v', 'My Song', (_) => false), '/v/My Song.mp4');
    });

    test('same song again gets (2), then (3)', () {
      final taken = {'/v/My Song.mp4', '/v/My Song (2).mp4'};
      expect(freeVideoPath('/v', 'My Song', taken.contains), '/v/My Song (3).mp4');
    });

    test('odd characters are still cleaned out of the name', () {
      expect(freeVideoPath('/v', 'Hey/You?', (_) => false), '/v/HeyYou.mp4');
    });
  });

  test('a finished video is moved, not left in the scratch folder', () async {
    final made = File('${dir.path}/finished.mp4')..writeAsStringSync('video');
    final to = await moveFile(made.path, '${dir.path}/Song.mp4');
    expect(File(to).readAsStringSync(), 'video');
    expect(made.existsSync(), isFalse);
  });

  test('old videos are listed, not deleted, newest first', () async {
    final old = File('${dir.path}/Old.mp4')..writeAsStringSync('x');
    old.setLastModifiedSync(DateTime.now().subtract(const Duration(days: 30)));
    File('${dir.path}/New.mp4').writeAsStringSync('xx');
    File('${dir.path}/notes.txt').writeAsStringSync('not a video');
    final list = await listVideosIn(dir);
    expect(list.map((v) => v.title), ['New', 'Old']);
    expect(old.existsSync(), isTrue);
    expect(list.first.bytes, 2);
  });

  test('info line reads like a person wrote it', () {
    expect(videoInfoLine(DateTime(2027, 1, 2, 15, 5), 48 * 1024 * 1024), '2 Jan, 3:05 PM · 48 MB');
    expect(videoInfoLine(DateTime(2027, 1, 2, 0, 30), 900 * 1024), '2 Jan, 12:30 AM · 900 KB');
    expect(sizeLabel(1536 * 1024 * 1024), '1.5 GB');
  });

  group('the "your video is waiting" reminder', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('remembers a finished video until it is looked at', () async {
      final f = File('${dir.path}/Song.mp4')..writeAsStringSync('x');
      await UnseenVideo.set(f.path);
      expect(await UnseenVideo.get(), f.path);
      await UnseenVideo.clear();
      expect(await UnseenVideo.get(), isNull);
    });

    test('forgets a video that was deleted', () async {
      await UnseenVideo.set('${dir.path}/gone.mp4');
      expect(await UnseenVideo.get(), isNull);
    });
  });

  testWidgets('My videos lists each video with its buttons', (t) async {
    SharedPreferences.setMockInitialValues({});
    final videos = [
      SavedVideo(path: '/v/A.mp4', title: 'Song A', made: DateTime(2027, 1, 2, 9), bytes: 10 * 1024 * 1024),
      SavedVideo(path: '/v/B.mp4', title: 'Song B', made: DateTime(2027, 1, 1, 9), bytes: 20 * 1024 * 1024),
    ];
    await t.pumpWidget(MaterialApp(theme: Brand.theme(), home: MyVideosScreen(load: () async => videos)));
    await t.pumpAndSettle();
    expect(find.text('Song A'), findsOneWidget);
    expect(find.text('Song B'), findsOneWidget);
    expect(find.text('Watch'), findsNWidgets(2));
    expect(find.byTooltip('Delete'), findsNWidgets(2));
  });

  testWidgets('My videos says so when empty', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(MaterialApp(theme: Brand.theme(), home: MyVideosScreen(load: () async => [])));
    await t.pumpAndSettle();
    expect(find.textContaining('No videos yet'), findsOneWidget);
  });
}
