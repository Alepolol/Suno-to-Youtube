import '../models/album_track.dart';
import '../models/lyric_line.dart';

/// Where each song starts in the joined album, in seconds.
List<double> trackStarts(List<AlbumTrack> tracks) {
  final starts = <double>[];
  var t = 0.0;
  for (final s in tracks) {
    starts.add(t);
    t += s.seconds;
  }
  return starts;
}

double albumSeconds(List<AlbumTrack> tracks) => tracks.fold(0.0, (a, s) => a + s.seconds);

/// A YouTube timestamp: "3:21", or "1:02:03" when the album passes an hour.
String formatStamp(double seconds, {bool hours = false}) {
  final s = seconds.floor();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return hours ? '$h:${two(m)}:${two(sec)}' : '${s ~/ 60}:${two(sec)}';
}

/// The tracklist for the YouTube description. YouTube turns these into
/// chapters when it starts at 0:00, has at least 3 songs and each song
/// is at least 10 seconds long.
String albumTracklist(List<AlbumTrack> tracks) {
  final starts = trackStarts(tracks);
  final hours = albumSeconds(tracks) >= 3600;
  return [
    for (var i = 0; i < tracks.length; i++) '${formatStamp(starts[i], hours: hours)} ${tracks[i].name}',
  ].join('\n');
}

/// Each song's name as an on-screen "lyric" line while that song plays
/// ("1. Song name"), drawn by the same engine as lyrics.
List<LyricLine> songNameLines(List<AlbumTrack> tracks) {
  final starts = trackStarts(tracks);
  return [
    for (var i = 0; i < tracks.length; i++)
      if (tracks[i].seconds > 2)
        LyricLine(text: '${i + 1}. ${tracks[i].name}', start: starts[i] + 0.5, end: starts[i] + tracks[i].seconds - 0.5),
  ];
}
