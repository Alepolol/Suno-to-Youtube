import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/models/album_track.dart';
import 'package:suno_to_youtube/models/style/video_style.dart';
import 'package:suno_to_youtube/models/video_draft.dart';
import 'package:suno_to_youtube/services/picker_service.dart';
import 'package:suno_to_youtube/services/render/album_audio.dart';
import 'package:suno_to_youtube/services/render/main_command.dart';
import 'package:suno_to_youtube/utils/album_timeline.dart';
import 'package:suno_to_youtube/utils/youtube_text.dart';

const _tracks = [
  AlbumTrack(path: 'a.mp3', name: 'Ilham', seconds: 201.4),
  AlbumTrack(path: 'b.m4a', name: 'Sarging', seconds: 185),
  AlbumTrack(path: 'c.wav', name: 'Too Shiny', seconds: 222.9),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('timestamps start at 0:00 and add up', () {
    expect(albumTracklist(_tracks), '0:00 Ilham\n3:21 Sarging\n6:26 Too Shiny');
    expect(formatStamp(3725, hours: true), '1:02:05');
  });

  test('song names show while each song plays', () {
    final lines = songNameLines(_tracks);
    expect(lines.map((l) => l.text), ['1. Ilham', '2. Sarging', '3. Too Shiny']);
    expect(lines[1].start, closeTo(201.9, 0.001));
  });

  test('YouTube text for an album: Full Album, tracklist, no lyric video', () {
    final t = buildYoutubeText(title: 'Night Shift - Optimist B', hasLyrics: true, tracklist: albumTracklist(_tracks), credit: false);
    expect(t.title, 'Night Shift - Optimist B (Full Album)');
    expect(t.description, contains('Tracklist:\n0:00 Ilham\n3:21 Sarging'));
    expect(t.tags, contains('full album'));
    expect(t.tags, isNot(contains('lyric video')));
  });

  test('join command brings every song to the same format', () {
    final c = buildAlbumJoinCommand(['a.mp3', 'b.m4a'], 'out.m4a').join(' ');
    expect(c, contains('concat=n=2:v=0:a=1[out]'));
    expect(c, contains('[1:a]aresample=48000'));
  });

  test('draft: album mode makes a job with all songs and names (Pro)', () {
    final d = VideoDraft();
    d.album.setOn(true);
    d.album.add(_tracks);
    d.album.move(2, 0); // Too Shiny first
    d.setCover(const PickedFile(path: 'c.png', name: 'c.png'));
    expect(d.audio!.path, 'c.wav');
    final pro = d.toJob(isPro: true);
    expect(pro.albumTracks, ['c.wav', 'a.mp3', 'b.m4a']);
    expect(pro.lyrics.first.text, '1. Too Shiny');
    expect(pro.isAlbum, isTrue);
    final free = d.toJob(isPro: false);
    expect(free.isAlbum, isTrue); // joining is free
    expect(free.lyrics, isEmpty); // names are Pro
  });

  test('dragged lyrics: saved, restored, and placed where dropped', () {
    const s = VideoStyle(lyricY: 0.3);
    expect(VideoStyle.decode(s.encode()).lyricY, closeTo(0.3, 0.001));
    expect(VideoStyle.decode(const VideoStyle().encode()).lyricY, isNull);
    final band = lyricBand(1920, aboveWaveform: true, lyricY: 0.3);
    expect(band.top + band.height / 2, closeTo(576, 1));
  });
}
