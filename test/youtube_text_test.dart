import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/youtube_text.dart';

void main() {
  test('lyric video text: song line, about, hashtags, credit. No lyrics.', () {
    final t = buildYoutubeText(
        title: 'Thank You Awak - Optimist B', about: 'For the one who stayed.  ', hasLyrics: true);
    expect(t.title, 'Thank You Awak - Optimist B (Lyric Video)');
    expect(t.description,
        'Thank You Awak by Optimist B\n\nFor the one who stayed.\n\n#ThankYouAwak #OptimistB #Suno #AIMusic\n\nVideo made with Suno to YouTube: $playLink');
    expect(t.tags, startsWith('Thank You Awak, Optimist B, Thank You Awak Optimist B, suno'));
    expect(t.tags, contains('lyric video'));
  });

  test('shorts, no about, no credit, no artist', () {
    final t = buildYoutubeText(title: 'Ilham', short: true, credit: false);
    expect(t.title, 'Ilham #Shorts');
    expect(t.description, 'Ilham\n\n#Ilham #Suno #AIMusic #Shorts');
    expect(t.tags, 'Ilham, suno, suno ai, ai music, shorts');
  });

  test('title already says lyrics, and long titles are cut to 100', () {
    expect(buildYoutubeText(title: 'Song (Lyrics)', hasLyrics: true).title, 'Song (Lyrics)');
    expect(buildYoutubeText(title: 'x' * 150).title.length, 100);
  });
}
