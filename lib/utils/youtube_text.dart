import 'title_split.dart';

/// Link to the app on Google Play, used in the optional credit line.
const playLink = 'https://play.google.com/store/apps/details?id=com.optimistcreative.suno_to_youtube';

/// Ready-to-paste text for YouTube's title, description and tags boxes.
class YoutubeText {
  const YoutubeText({required this.title, required this.description, required this.tags});
  final String title;
  final String description;

  /// Comma separated, the way YouTube's tags box takes them.
  final String tags;
}

/// Writes the YouTube text for a song.
///
/// [title] is the video title as typed in the app ("Song - Artist").
/// [lyricsText] is the lyrics as pasted or read from Suno (section tags
/// like [Verse] are removed, verse breaks kept). [hasLyrics] says whether
/// the lyrics are actually on screen (adds "(Lyric Video)").
/// [short] is for the Shorts version. [credit] adds one line about the app.
YoutubeText buildYoutubeText({
  required String title,
  String lyricsText = '',
  bool hasLyrics = false,
  bool short = false,
  bool credit = true,
}) {
  final parts = splitTitle(title);
  final song = parts.song.isEmpty ? title.trim() : parts.song;
  final artist = parts.artist;

  // --- Title (YouTube allows 100 characters) ---
  var t = title.trim().isEmpty ? song : title.trim();
  if (hasLyrics && !t.toLowerCase().contains('lyric')) t = '$t (Lyric Video)';
  if (short) t = '$t #Shorts';
  if (t.length > 100) t = t.substring(0, 100).trim();

  // --- Description (YouTube allows 5000 characters) ---
  final d = StringBuffer(artist == null ? song : '$song by $artist');
  final lyrics = cleanLyricsForDescription(lyricsText);
  if (lyrics.isNotEmpty) {
    d
      ..writeln()
      ..writeln()
      ..writeln('Lyrics:')
      ..write(lyrics);
  }
  d
    ..writeln()
    ..writeln()
    ..write(hashtags(song: song, artist: artist, short: short));
  if (credit) {
    d
      ..writeln()
      ..writeln()
      ..write('Video made with Suno to YouTube: $playLink');
  }
  var desc = d.toString();
  if (desc.length > 5000) desc = desc.substring(0, 5000);

  // --- Tags (YouTube allows about 500 characters in total) ---
  final tags = <String>[
    song,
    ?artist,
    if (artist != null) '$song $artist',
    'suno',
    'suno ai',
    'ai music',
    if (hasLyrics) ...['lyric video', '$song lyrics'],
    if (short) 'shorts',
  ];
  final seen = <String>{};
  final kept = <String>[];
  var length = 0;
  for (final tag in tags) {
    final clean = tag.replaceAll(',', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty || !seen.add(clean.toLowerCase())) continue;
    if (length + clean.length + 1 > 480) break;
    kept.add(clean);
    length += clean.length + 1;
  }

  return YoutubeText(title: t, description: desc, tags: kept.join(', '));
}

/// Lyrics without Suno's section tags or performance notes, keeping a
/// blank line between verses, with no blank lines at the start or end.
String cleanLyricsForDescription(String raw) {
  final out = <String>[];
  for (final line in raw.split('\n')) {
    final isTag = RegExp(r'^\s*\[[^\]]*\]\s*$').hasMatch(line);
    final clean = line.replaceAll(RegExp(r'\[[^\]]*\]|\([^)]*\)'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty || isTag) {
      if (out.isNotEmpty && out.last.isNotEmpty) out.add(''); // verse break
      continue;
    }
    out.add(clean);
  }
  while (out.isNotEmpty && out.last.isEmpty) {
    out.removeLast();
  }
  return out.join('\n');
}

/// "#ThankYouAwak #OptimistB #Suno #AIMusic", plus #Shorts for Shorts.
String hashtags({required String song, String? artist, bool short = false}) {
  String tag(String s) => '#${s.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '')}';
  return [
    tag(song),
    if (artist != null) tag(artist),
    '#Suno',
    '#AIMusic',
    if (short) '#Shorts',
  ].where((h) => h.length > 1).join(' ');
}
