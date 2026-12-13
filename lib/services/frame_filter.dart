import 'frame_options.dart';

/// Writes the FFmpeg "filter" recipe that places the picture inside the frame.
/// The result always ends in a stream called [v] that the video uses.
String buildFrameFilter(VideoShape shape, FitStyle fit) {
  const finish = 'setsar=1,format=yuv420p[v]';

  final w = shape.width, h = shape.height;
  if (w == null || h == null) {
    // "Same as photo": long side becomes 1920, the other side follows the
    // photo's shape (-2 keeps it an even number, which video needs).
    return "[0:v]scale='if(gte(iw,ih),1920,-2)':'if(gte(iw,ih),-2,1920)',$finish";
  }

  // Shrink to fit inside the frame (whole picture visible).
  final fitInside = 'scale=$w:$h:force_original_aspect_ratio=decrease';
  // Grow to cover the frame, then trim what sticks out.
  final cover = 'scale=$w:$h:force_original_aspect_ratio=increase,crop=$w:$h';

  switch (fit) {
    case FitStyle.crop:
      return '[0:v]$cover,$finish';
    case FitStyle.black:
      return '[0:v]$fitInside,pad=$w:$h:(ow-iw)/2:(oh-ih)/2:black,$finish';
    case FitStyle.blur:
      return '[0:v]split=2[a][b];'
          '[a]$cover,boxblur=40:3[bg];'
          '[b]$fitInside[fg];'
          '[bg][fg]overlay=(W-w)/2:(H-h)/2,$finish';
  }
}
