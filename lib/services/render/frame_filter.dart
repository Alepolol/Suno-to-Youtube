import '../../models/frame_options.dart';

/// Writes the FFmpeg "filter" recipe that places ONE picture inside the frame.
/// It runs once per picture (step 1 of the render), so slow effects like
/// blur only happen once instead of on every video frame.
///
/// [width]/[height] force an exact frame size. Used for slideshows in
/// "Same as photo" mode, where every photo must match the first one's size.
///
/// [shade] darkens the bottom of the picture so the waveform and lyrics
/// stay readable on bright covers.
String buildFrameFilter(
  VideoShape shape,
  FitStyle fit, {
  int? width,
  int? height,
  bool shade = false,
}) {
  final finish = shade ? 'setsar=1,$_shadeBottom[v]' : 'setsar=1[v]';

  final w = width ?? shape.width, h = height ?? shape.height;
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

/// Fades the bottom 45% of the picture towards black (up to 65% darker
/// at the very bottom). Works at any frame size because it uses H.
const _shadeBottom = "format=rgb24,geq="
    "r='r(X,Y)*(1-0.65*max(0,(Y-H*0.55)/(H*0.45)))':"
    "g='g(X,Y)*(1-0.65*max(0,(Y-H*0.55)/(H*0.45)))':"
    "b='b(X,Y)*(1-0.65*max(0,(Y-H*0.55)/(H*0.45)))'";
