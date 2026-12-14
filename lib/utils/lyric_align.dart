import 'dart:math' as math;
import 'dart:typed_data';

import 'word_times.dart';

/// A word the AI heard, and when it started (seconds).
class HeardWord {
  const HeardWord(this.text, this.start);
  final String text;
  final double start;
}

/// Result of matching the pasted lyrics to what the AI heard.
class AlignResult {
  const AlignResult(this.starts, this.guessed, [this.wordTimes = const []]);

  /// Start time (seconds) for every lyric line.
  final List<double> starts;

  /// True for lines the AI didn't hear clearly; their time was estimated
  /// from the lines around them. The review screen highlights these.
  final List<bool> guessed;

  /// For each line, when each of its words was heard (absolute seconds,
  /// null = not heard). Same word split as lineWords().
  final List<List<double?>> wordTimes;

  int get matchedLines => guessed.where((g) => !g).length;

  /// Share of lines timed from real hearing (0.0 to 1.0).
  double get quality => starts.isEmpty ? 0 : matchedLines / starts.length;
}

/// Lowercase, letters/digits only, so "Receipts," and "receipts" match.
String normWord(String w) => w.toLowerCase().replaceAll(RegExp(r"[^a-z0-9]"), '');

/// How alike two words are, 0.0 to 1.0 (based on edit distance).
double wordSimilarity(String a, String b) {
  if (a == b) return 1;
  if (a.isEmpty || b.isEmpty) return 0;
  final prev = List<int>.generate(b.length + 1, (j) => j);
  final cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      cur[j] = math.min(math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
    }
    prev.setAll(0, cur);
  }
  return 1 - prev[b.length] / math.max(a.length, b.length);
}

/// Matches each lyric line to the moment it is sung.
///
/// How: lines up the lyric words with the heard words in order (like
/// lining up two lists and allowing gaps), scoring exact matches highest
/// and near-misses ("receives" for "receipts") a bit. Each line then
/// starts at its first matched word. Lines with no matched word get a
/// time between their neighbours.
AlignResult alignLyrics(List<String> lines, List<HeardWord> heard) {
  // Lyric words, remembering which line each came from.
  final lw = <String>[];
  final lineOf = <int>[];
  final tokOf = <int>[]; // which word of its line
  final wordTimes = <List<double?>>[];
  for (var i = 0; i < lines.length; i++) {
    final words = lineWords(lines[i]);
    wordTimes.add(List<double?>.filled(words.length, null));
    for (var t = 0; t < words.length; t++) {
      final n = normWord(words[t]);
      if (n.isNotEmpty) {
        lw.add(n);
        lineOf.add(i);
        tokOf.add(t);
      }
    }
  }
  final hw = <String>[];
  final ht = <double>[];
  for (final h in heard) {
    final n = normWord(h.text);
    if (n.isNotEmpty) {
      hw.add(n);
      ht.add(h.start);
    }
  }

  const gap = -1;
  int score(String a, String b) {
    if (a == b) return 2;
    return wordSimilarity(a, b) >= 0.6 ? 1 : -1;
  }

  final n = lw.length, m = hw.length;
  final cols = m + 1;
  final s = Int32List((n + 1) * cols);
  for (var i = 1; i <= n; i++) {
    s[i * cols] = i * gap;
  }
  for (var j = 1; j <= m; j++) {
    s[j] = j * gap;
  }
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      final diag = s[(i - 1) * cols + j - 1] + score(lw[i - 1], hw[j - 1]);
      final up = s[(i - 1) * cols + j] + gap;
      final left = s[i * cols + j - 1] + gap;
      s[i * cols + j] = math.max(diag, math.max(up, left));
    }
  }

  // Walk back to find which lyric word matched which heard word.
  final match = <int, int>{};
  var i = n, j = m;
  while (i > 0 && j > 0) {
    final sc = score(lw[i - 1], hw[j - 1]);
    if (s[i * cols + j] == s[(i - 1) * cols + j - 1] + sc) {
      if (sc > 0) match[i - 1] = j - 1;
      i--;
      j--;
    } else if (s[i * cols + j] == s[(i - 1) * cols + j] + gap) {
      i--;
    } else {
      j--;
    }
  }

  final starts = List<double?>.filled(lines.length, null);
  final keys = match.keys.toList()..sort();
  for (final k in keys) {
    starts[lineOf[k]] ??= ht[match[k]!];
    wordTimes[lineOf[k]][tokOf[k]] = ht[match[k]!];
  }
  final guessed = [for (final st in starts) st == null];

  // Fill unheard lines between their neighbours, and keep times in order.
  final out = List<double>.filled(lines.length, 0);
  for (var k = 0; k < lines.length; k++) {
    final known = starts[k];
    if (known != null) {
      out[k] = known;
      continue;
    }
    final prev = k > 0 ? out[k - 1] : 0.0;
    double? next;
    for (var q = k + 1; q < lines.length; q++) {
      if (starts[q] != null) {
        next = starts[q];
        break;
      }
    }
    out[k] = next == null ? prev + 2 : (prev + next) / 2;
  }
  for (var k = 1; k < out.length; k++) {
    if (out[k] <= out[k - 1]) out[k] = out[k - 1] + 0.3;
  }
  return AlignResult(out, guessed, wordTimes);
}

/// Guesses whether lyrics are mostly Malay or English, for the AI.
String guessLanguage(List<String> lines) {
  const malay = {
    'aku', 'kau', 'yang', 'dan', 'tak', 'tidak', 'ini', 'itu', 'dengan', 'untuk',
    'kita', 'kami', 'nak', 'dia', 'di', 'ke', 'dari', 'ada', 'pun', 'lagi',
    'saja', 'sudah', 'dah', 'akan', 'boleh', 'cinta', 'hati', 'kasih', 'masih', 'bila',
  };
  var total = 0, hits = 0;
  for (final l in lines) {
    for (final w in l.split(RegExp(r'\s+'))) {
      final n = normWord(w);
      if (n.isEmpty) continue;
      total++;
      if (malay.contains(n)) hits++;
    }
  }
  return total > 0 && hits / total >= 0.12 ? 'ms' : 'en';
}
