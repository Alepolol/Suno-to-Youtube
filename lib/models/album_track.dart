/// One song in an album: where it is, the name shown for it, and how long it is.
class AlbumTrack {
  const AlbumTrack({required this.path, required this.name, required this.seconds});

  final String path;
  final String name;
  final double seconds;

  AlbumTrack rename(String newName) => AlbumTrack(path: path, name: newName, seconds: seconds);
}
