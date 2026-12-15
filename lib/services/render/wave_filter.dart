import '../../models/style/wave_style.dart';

/// Builds the FFmpeg recipe for the animated sound wave.
///
/// Every style is drawn in plain white first, then only its shape (the
/// "alpha") is kept and filled with the theme colour or gradient. That way
/// all 6 styles share one colouring step.
///
/// The bar styles draw a tiny low-resolution wave and blow it up with
/// blocky scaling. That is far lighter on a phone than FFmpeg's real
/// frequency-bar filter, which ran out of memory in testing.
///
/// Output label [out] is a see-through picture [width] x [height].
String buildWaveFilter({
  required WaveStyle style,
  required String audio,
  required int width,
  required int height,
  required int fps,
  required int startColor,
  required int endColor,
  String out = '[wave]',
}) {
  final w = width, h = height;
  String waves(String size, String mode) =>
      '${audio}aformat=channel_layouts=mono,showwaves=s=$size:mode=$mode:rate=$fps:scale=sqrt:draw=full:colors=white,'
          'format=rgba,alphaextract';
  // A single still frame, worked out once and then repeated forever (cheap).
  String still(String expr, String fmt) => 'color=c=black:s=${w}x$h:r=$fps:d=${1 / fps},format=$fmt,$expr,loop=loop=-1:size=1';
  final blocky = 'scale=$w:$h:flags=neighbor,format=gray';
  // Gaps between bars (and between LED rows).
  final stripes = still(r"geq=lum='if(lt(mod(X\,30)\,22)\,255\,0)'", 'gray');
  final grid = still(r"geq=lum='if(lt(mod(X\,30)\,22)*lt(mod(Y\,16)\,11)\,255\,0)'", 'gray');

  final shape = <String>[];
  switch (style) {
    case WaveStyle.classic:
      shape.add('${waves('${w}x$h', 'cline')}[wa]');
    case WaveStyle.line:
      shape.add('${waves('${w}x$h', 'p2p')},dilation,dilation,dilation[wa]');
    case WaveStyle.peaks:
      shape.add('${waves('${w}x$h', 'line')}[wa]');
    case WaveStyle.bars:
      shape
        ..add('${waves('48x$h', 'cline')},$blocky[wv0]')
        ..add('$stripes[st]')
        ..add('[wv0][st]blend=all_mode=multiply[wa]');
    case WaveStyle.led:
      shape
        ..add('${waves('48x$h', 'cline')},$blocky[wv0]')
        ..add('$grid[st]')
        ..add('[wv0][st]blend=all_mode=multiply[wa]');
    case WaveStyle.skyline:
      // Draw a wave twice as tall and keep only the top half: bars that
      // rise from the bottom edge.
      shape
        ..add('${waves('48x${h * 2}', 'cline')},crop=48:$h:0:0,$blocky[wv0]')
        ..add('$stripes[st]')
        ..add('[wv0][st]blend=all_mode=multiply[wa]');
  }

  return [
    ...shape,
    '${still(_gradient(startColor, endColor), 'rgb24')},format=rgba[wc]',
    '[wc][wa]alphamerge$out',
  ].join(';');
}

/// Left-to-right colour fade as a geq recipe (a flat colour if both match).
String _gradient(int a, int b) {
  String ch(int shift) {
    final x = (a >> shift) & 0xFF, y = (b >> shift) & 0xFF;
    return x == y ? '$x' : '$x+(${y - x})*X/W';
  }

  return "geq=r='${ch(16)}':g='${ch(8)}':b='${ch(0)}'";
}
