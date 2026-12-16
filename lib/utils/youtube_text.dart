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
/// [about] is what the user wrote about the song (optional). The lyrics
/// are left out on purpose: they're already on screen in the video.
/// [hasLyrics] adds "(Lyric Video)" to the title. [short] is for the
/// Shorts version. [credit] adds one line about the app.
YoutubeText buildYoutubeText({
  required String title,
  String about = '',
  bool hasLyrics = false,
  bool short = false,
  bool credit = true,
  String tracklist = '',
}) {
  final album = tracklist.isNotEmpty;
  final parts = splitTitle(title);
  final song = parts.song.isEmpty ? title.trim() : parts.song;
  final artist = parts.artist;

  // --- Title (YouTube allows 100 characters) ---
  var t = title.trim().isEmpty ? song : title.trim();
  if (album && !t.toLowerCase().contains('album')) t = '$t (Full Album)';
  if (!album && hasLyrics && !t.toLowerCase().contains('lyric')) t = '$t (Lyric Video)';
  if (short) t = '$t #Shorts';
  if (t.length > 100) t = t.substring(0, 100).trim();

  // --- Description (YouTube allows 5000 characters) ---
  final blocks = <String>[
    artist == null ? song : '$song by $artist',
    if (about.trim().isNotEmpty) about.trim(),
    if (album) 'Tracklist:\n$tracklist',
    hashtags(song: song, artist: artist, short: short),
    if (credit) 'Video made with Suno to YouTube: $playLink',
  ];
  var desc = blocks.join('\n\n');
  if (desc.length > 5000) desc = desc.substring(0, 5000);

  // --- Tags (YouTube allows about 500 characters in total) ---
  final tags = <String>[
    song,
    ?artist,
    if (artist != null) '$song $artist',
    'suno',
    'suno ai',
    'ai music',
    if (album) ...['full album', '$song album'],
    if (!album && hasLyrics) ...['lyric video', '$song lyrics'],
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
