/// FFmpeg recipe that joins an album's songs, in order, into one track.
///
/// Every song is first brought to the same format (48 kHz stereo), because
/// Suno MP3s, M4As and WAVs don't all match and FFmpeg can only join
/// identical streams. Cover art inside the files is ignored.
List<String> buildAlbumJoinCommand(List<String> songPaths, String outPath) {
  final args = <String>['-y'];
  for (final p in songPaths) {
    args.addAll(['-i', p]);
  }
  final n = songPaths.length;
  final f = StringBuffer();
  for (var i = 0; i < n; i++) {
    f.write('[$i:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo[a$i];');
  }
  for (var i = 0; i < n; i++) {
    f.write('[a$i]');
  }
  f.write('concat=n=$n:v=0:a=1[out]');
  return [
    ...args,
    '-filter_complex', f.toString(),
    '-map', '[out]',
    '-c:a', 'aac', '-b:a', '256k',
    outPath,
  ];
}
