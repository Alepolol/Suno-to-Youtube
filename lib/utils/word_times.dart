import 'dart:math' as math;

/// The words of a lyric line, the same way everything else splits them.
List<String> lineWords(String text) => text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

/// When each word of a line should light up, in seconds after the line
/// starts. Uses the AI's word times where it heard them and spreads the
/// rest evenly in between. With no word times at all (tap-synced lines),
/// words are spread over the line, longer words taking a bit longer.
///
/// Always returns one time per word, in order, inside the line.
List<double> resolveWordOffsets(String text, List<double?>? known, double seconds) {
  final words = lineWords(text);
  final n = words.length;
  if (n == 0) return const [];
  final last = math.max(0.0, seconds * 0.85); // leave time to read the full line

  if (known == null || known.length != n || known.every((k) => k == null)) {
    final weights = [for (final w in words) w.length + 2];
    final total = weights.fold<int>(0, (a, b) => a + b);
    final out = <double>[];
    var t = 0.0;
    for (final w in weights) {
      out.add(t);
      t += last * w / total;
    }
    return out;
  }

  // Keep heard times inside the line and in order.
  final out = List<double?>.filled(n, null);
  var floor = 0.0;
  for (var i = 0; i < n; i++) {
    final k = known[i];
    if (k == null) continue;
    final v = k.clamp(floor, last).toDouble();
    out[i] = v;
    floor = v;
  }
  // Fill the gaps between known words evenly.
  var i = 0;
  while (i < n) {
    if (out[i] != null) {
      i++;
      continue;
    }
    var j = i;
    while (j < n && out[j] == null) {
      j++;
    }
    final from = i == 0 ? 0.0 : out[i - 1]!;
    final to = j < n ? out[j]! : last;
    final gap = j - i;
    for (var g = 0; g < gap; g++) {
      out[i + g] = i == 0 && g == 0 ? from : from + (to - from) * (g + 1) / (gap + 1);
    }
    i = j;
  }
  return [for (final v in out) v!];
}
