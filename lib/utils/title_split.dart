/// Splits a video title like "Thank You Awak - Optimist B (Lyric Video)"
/// into the song ("Thank You Awak") and the artist ("Optimist B") for the
/// title card. Bracketed extras like "(Lyric Video)" are dropped.
/// No " - " in the title: the whole thing is the song, no artist.
({String song, String? artist}) splitTitle(String title) {
  final clean = title.replaceAll(RegExp(r'\s*[(\[][^)\]]*[)\]]'), '').replaceAll(RegExp(r'\s+'), ' ').trim().replaceFirst(RegExp(r'^[-–—|]\s*'), '');
  final dash = RegExp(r'\s+[-–—|]\s+').firstMatch(clean);
  if (dash == null) return (song: clean, artist: null);
  final song = clean.substring(0, dash.start).trim();
  final artist = clean.substring(dash.end).trim();
  if (song.isEmpty) return (song: artist, artist: null);
  return (song: song, artist: artist.isEmpty ? null : artist);
}
