import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/youtube_text.dart';

void main() {
  const lyrics = '[Verse 1]\nWe had big plans\nOn a borrowed street (soft)\n\n[Chorus]\nThank you awak\nThank you awak\n';

  test('lyric video text', () {
    final t = buildYoutubeText(title: 'Thank You Awak - Optimist B', lyricsText: lyrics, hasLyrics: true);
    expect(t.title, 'Thank You Awak - Optimist B (Lyric Video)');
    expect(t.description, startsWith('Thank You Awak by Optimist B\n\nLyrics:\nWe had big plans\nOn a borrowed street\n\nThank you awak'));
    expect(t.description, isNot(contains('[Verse')));
    expect(t.description, isNot(contains('(soft)')));
    expect(t.description, contains('#ThankYouAwak #OptimistB #Suno #AIMusic'));
    expect(t.description, endsWith(playLink));
    expect(t.tags, startsWith('Thank You Awak, Optimist B, Thank You Awak Optimist B, suno'));
    expect(t.tags, contains('lyric video'));
  });

  test('shorts, no credit, no artist', () {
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
