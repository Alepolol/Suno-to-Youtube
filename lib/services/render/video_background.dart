import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/return_code.dart';
import 'package:path_provider/path_provider.dart';

import 'hdr_lut.dart';

/// Phone-side helpers for a video used as the background (Pro).
class VideoBackground {
  /// Which kind of HDR the video is (washed-out colours unless fixed),
  /// or null for a normal video.
  static Future<HdrKind?> hdrKind(String videoPath) async {
    final session = await FFprobeKit.getMediaInformation(videoPath);
    final streams = session.getMediaInformation()?.getStreams() ?? const [];
    for (final s in streams) {
      if (s.getType() == 'video') return hdrKindOf(s.getStringProperty('color_transfer'));
    }
    return null;
  }

  /// Writes the HDR colour fix table into [folder] and returns the FFmpeg
  /// filter that applies it. Empty text for a normal video.
  static Future<String> colourFix(HdrKind? kind, String folder) async {
    if (kind == null) return '';
    final cube = '$folder/hdr_${kind.name}.cube';
    await File(cube).writeAsString(buildHdrCube(kind));
    return hdrFixFilter(cube);
  }

  /// Grabs one still frame (1 second in, or the first frame for very short
  /// clips) as a PNG, with HDR colours fixed. Used for previews, the style
  /// screen and sizing the frame. Null if the video can't be read.
  static Future<String?> grabStill(String videoPath) async {
    final tmp = await getTemporaryDirectory();
    final folder = Directory('${tmp.path}/video_stills');
    await folder.create(recursive: true);
    final out = '${folder.path}/still_${DateTime.now().millisecondsSinceEpoch}.png';
    final fix = await colourFix(await hdrKind(videoPath), folder.path);
    for (final at in ['1', '0']) {
      final session = await FFmpegKit.executeWithArguments([
        '-y', '-ss', at, '-i', videoPath,
        '-frames:v', '1',
        if (fix.isNotEmpty) ...['-vf', fix],
        out,
      ]);
      if (ReturnCode.isSuccess(await session.getReturnCode()) && await File(out).exists()) return out;
    }
    return null;
  }
}

/// FFmpeg recipe that applies an HDR fix table: reads the video's colours
/// as HDR (BT.2020), runs them through the table, and hands on normal colours.
String hdrFixFilter(String cubePath) => 'scale=in_color_matrix=bt2020:in_range=tv:out_range=pc,'
    "format=gbrp16le,lut3d=file='$cubePath':interp=tetrahedral";
