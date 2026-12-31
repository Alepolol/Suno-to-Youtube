import 'dart:io';
import 'dart:typed_data';

import 'beat_finder.dart';
import 'ffmpeg_runner.dart';

/// Gets the song's sound as plain numbers and finds its beats.
/// FFmpeg turns the part of the song the video uses into one channel of
/// raw sound at 11 kHz (plenty for finding beats, and small: about 2.6 MB
/// for 4 minutes). For a Shorts clip it starts at the clip's start, so
/// beat times line up with the video.
Future<Beats> beatsOf(
  FfmpegRunner runner, {
  required String audioPath,
  required String folder,
  double start = 0,
  double? seconds,
}) async {
  const rate = 11025;
  final raw = '$folder/beats.raw';
  await runner.run([
    '-y',
    if (start > 0) ...['-ss', start.toStringAsFixed(3)],
    '-i', audioPath,
    if (seconds != null) ...['-t', seconds.toStringAsFixed(3)],
    '-vn', '-ac', '1', '-ar', '$rate', '-f', 'f32le', raw,
  ]);
  final bytes = await File(raw).readAsBytes();
  final data = ByteData.sublistView(bytes);
  final samples = Float32List(bytes.length ~/ 4);
  for (var i = 0; i < samples.length; i++) {
    samples[i] = data.getFloat32(i * 4, Endian.little);
  }
  return findBeats(samples, rate);
}
