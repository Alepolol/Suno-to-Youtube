import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/utils/title_split.dart';

void main() {
  test('splits song and artist, drops extras', () {
    expect(splitTitle('Thank You Awak - Optimist B (Lyric Video)'), (song: 'Thank You Awak', artist: 'Optimist B'));
    expect(splitTitle('Optimist B & Maya - 67 (Take care sayang)'), (song: 'Optimist B & Maya', artist: '67'));
    expect(splitTitle('Worse Than Death'), (song: 'Worse Than Death', artist: null));
    expect(splitTitle('Terima Kasih Ya Allah [Official]'), (song: 'Terima Kasih Ya Allah', artist: null));
    expect(splitTitle(' - Optimist B'), (song: 'Optimist B', artist: null));
  });
}
