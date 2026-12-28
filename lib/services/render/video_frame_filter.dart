import '../../models/frame_options.dart';

/// FFmpeg recipe that fits a background VIDEO into the frame, on every
/// frame of the video. Reads input [input] and gives [output].
///
/// Same looks as the photo framing ([buildFrameFilter]), but built to run
/// per frame: the blurred fill is blurred at quarter size (16x less work,
/// looks the same once blurred), and [colourFix] (HDR) is applied after
/// shrinking the video, so the colour work runs on fewer pixels.
String buildVideoFrameFilter({
  required int width,
  required int height,
  required FitStyle fit,
  required int fps,
  String colourFix = '',
  String input = '[0:v]',
  String output = '[p0]',
  bool toYuv = false,
}) {
  final w = width, h = height;
  // Drop extra frames first (a 60fps video only needs [fps]).
  final pre = 'fps=$fps';
  final fix = colourFix.isEmpty ? '' : ',$colourFix';
  final fitInside = 'scale=$w:$h:force_original_aspect_ratio=decrease';
  final cover = 'scale=$w:$h:force_original_aspect_ratio=increase,crop=$w:$h';
  // When saving a prepared clip, store normal video colours (not RGB).
  final finish = toYuv ? 'setsar=1,format=yuv420p' : 'setsar=1';

  switch (fit) {
    case FitStyle.crop:
      return '$input$pre,$cover$fix,$finish$output';
    case FitStyle.black:
      return '$input$pre,$fitInside$fix,pad=$w:$h:(ow-iw)/2:(oh-ih)/2:black,$finish$output';
    case FitStyle.blur:
      final qw = _even(w / 4), qh = _even(h / 4);
      return '$input$pre$fix,split=2[va][vb];'
          '[va]scale=$qw:$qh:force_original_aspect_ratio=increase,crop=$qw:$qh,gblur=sigma=10:steps=3,scale=$w:$h[vbg];'
          '[vb]$fitInside[vfg];'
          '[vbg][vfg]overlay=(W-w)/2:(H-h)/2,$finish$output';
  }
}

int _even(double v) {
  final n = v.round();
  return n.isOdd ? n + 1 : n;
}
