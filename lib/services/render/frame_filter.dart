import '../../models/frame_options.dart';

/// Writes the FFmpeg "filter" recipe that places ONE picture inside the frame.
/// It runs once per picture (step 1 of the render), so slow effects like
/// blur only happen once instead of on every video frame.
///
/// [width]/[height] force an exact frame size. Used for slideshows in
/// "Same as photo" mode, where every photo must match the first one's size.
///
/// [shade] darkens the parts of the picture where the waveform and lyrics
/// sit, so they stay readable on bright covers.
String buildFrameFilter(
  VideoShape shape,
  FitStyle fit, {
  int? width,
  int? height,
  Shade shade = Shade.none,
}) {
  final finish = shade.isNone ? 'setsar=1[v]' : 'setsar=1,${shadeFilter(shade)}[v]';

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
          // gblur, not boxblur: boxblur only exists in GPL builds of FFmpeg.
          '[a]$cover,gblur=sigma=40:steps=3[bg];'
          '[b]$fitInside[fg];'
          '[bg][fg]overlay=(W-w)/2:(H-h)/2,$finish';
  }
}

/// Which parts of the picture get darkened.
class Shade {
  const Shade({this.top = false, this.middle = false, this.bottom = false});
  static const none = Shade();
  final bool top, middle, bottom;
  bool get isNone => !top && !middle && !bottom;
}

/// Darkening recipe. Each area multiplies the brightness:
/// - bottom: fades the bottom 45% towards black (up to 65% darker at the edge)
/// - top: the same, mirrored
/// - middle: a soft 40% dimming band across the centre
/// Works at any frame size because it uses H.
String shadeFilter(Shade s) {
  final k = shadeFactor(s);
  return "format=rgb24,geq=r='r(X,Y)*$k':g='g(X,Y)*$k':b='b(X,Y)*$k'";
}

/// How much each row keeps of its brightness (1 = untouched), as an
/// FFmpeg expression using Y (row) and H (frame height).
String shadeFactor(Shade s) {
  final parts = <String>[
    if (s.bottom) '(1-0.65*max(0,(Y-H*0.55)/(H*0.45)))',
    if (s.top) '(1-0.65*max(0,(H*0.45-Y)/(H*0.45)))',
    if (s.middle) '(1-0.4*max(0,1-abs(Y-H*0.5)/(H*0.25)))',
  ];
  return parts.join('*');
}

/// Turns any picture into a see-through black "shade" layer of the same
/// size: the same darkening as [shadeFilter], but made ONCE and laid over
/// a video, instead of recalculating every pixel of every frame.
String shadeMaskFilter(Shade s) {
  final k = shadeFactor(s);
  return "[0:v]format=rgba,geq=r='0':g='0':b='0':a='255*(1-$k)'[v]";
}
