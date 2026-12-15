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
/// A word's consonant "skeleton": vowels dropped, doubled letters merged.
/// Sounds survive mishearing better than spelling does:
/// "alhamdulillah" -> "lhmdlh", "i'll humble it" -> "lhmblt".
String consonantSkeleton(String w) {
  final c = w.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '').replaceAll(RegExp(r'[aeiouy]'), '');
  final out = StringBuffer();
  for (var i = 0; i < c.length; i++) {
    if (i == 0 || c[i] != c[i - 1]) out.write(c[i]);
  }
  return out.toString();
}

/// Long lyric words (Alhamdulillah, InsyaAllah, Subhanallah...) are often
/// heard as 2 or 3 English words. True if [lyric] sounds like [heardJoined].
bool soundsLikeSplit(String lyric, String heardJoined) {
  if (lyric.length < 7) return false;
  final a = consonantSkeleton(lyric), b = consonantSkeleton(heardJoined);
  if (a.length < 4 || b.isEmpty) return false;
  return wordSimilarity(a, b) >= 0.6;
}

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
  // One long lyric word matching 2 or 3 heard words joined together.
  int split(int i, int j, int count) =>
      j >= count && soundsLikeSplit(lw[i - 1], [for (var q = j - count; q < j; q++) hw[q]].join()) ? 1 : -99;
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      final diag = s[(i - 1) * cols + j - 1] + score(lw[i - 1], hw[j - 1]);
      final up = s[(i - 1) * cols + j] + gap;
      final left = s[i * cols + j - 1] + gap;
      var best = math.max(diag, math.max(up, left));
      if (lw[i - 1].length >= 7) {
        if (j >= 2) best = math.max(best, s[(i - 1) * cols + j - 2] + split(i, j, 2));
        if (j >= 3) best = math.max(best, s[(i - 1) * cols + j - 3] + split(i, j, 3));
      }
      s[i * cols + j] = best;
    }
  }

  // Walk back to find which lyric word matched which heard word.
  // [paired] also keeps the "lined up but didn't look alike" pairs: the AI
  // heard *something* at that moment, just the wrong word (e.g.
  // "Alhamdulillah" heard as "I'll humble it").
  final match = <int, int>{};
  final paired = <int, int>{};
  var i = n, j = m;
  while (i > 0 && j > 0) {
    final sc = score(lw[i - 1], hw[j - 1]);
    final here = s[i * cols + j];
    if (lw[i - 1].length >= 7) {
      var took = 0;
      for (final count in const [2, 3]) {
        if (j >= count && split(i, j, count) > 0 && here == s[(i - 1) * cols + j - count] + 1) {
          took = count;
          break;
        }
      }
      if (took > 0) {
        match[i - 1] = j - took; // the word starts at the first heard piece
        paired[i - 1] = j - took;
        i--;
        j -= took;
        continue;
      }
    }
    if (here == s[(i - 1) * cols + j - 1] + sc) {
      if (sc > 0) match[i - 1] = j - 1;
      paired[i - 1] = j - 1;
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

  // A line's first words were misheard: if something was heard for them
  // after the previous line ended and before this line's first clear word,
  // that's when the line really started.
  var prevEnd = double.negativeInfinity; // last clear word of earlier lines
  for (var line = 0; line < lines.length; line++) {
    final idx = [for (var k = 0; k < n; k++) if (lineOf[k] == line) k];
    final firstClear = idx.where(match.containsKey).firstOrNull;
    if (firstClear != null) {
      final clearTime = ht[match[firstClear]!];
      for (final k in idx) {
        if (k == firstClear) break;
        final p = paired[k];
        if (p == null) continue;
        final t = ht[p];
        if (t > prevEnd && t < clearTime) {
          starts[line] = t;
          wordTimes[line][tokOf[k]] = t;
          break;
        }
      }
    }
    for (final k in idx) {
      if (match.containsKey(k)) prevEnd = math.max(prevEnd, ht[match[k]!]);
    }
  }

  // Fill unheard lines. Between two heard lines: share the gap by how many
  // words each line has. After the last heard line: a line takes about
  // 0.45 s a word to sing (at least 2 s).
  int wordsIn(int k) => math.max(1, lineWords(lines[k]).length);
  double singTime(int k) => math.max(2.0, wordsIn(k) * 0.45);
  final out = List<double>.filled(lines.length, 0);
  var k = 0;
  while (k < lines.length) {
    if (starts[k] != null) {
      out[k] = starts[k]!;
      k++;
      continue;
    }
    var q = k;
    while (q < lines.length && starts[q] == null) {
      q++;
    }
    // Lines k..q-1 were not heard.
    if (q < lines.length && k > 0) {
      final a = out[k - 1], b = starts[q]!;
      final total = [for (var x = k - 1; x < q; x++) wordsIn(x)].fold<int>(0, (p, c) => p + c);
      var acc = 0;
      for (var x = k; x < q; x++) {
        acc += wordsIn(x - 1);
        out[x] = a + (b - a) * acc / total;
      }
    } else if (q < lines.length) {
      // Unheard lines before the first heard one: songs usually open with
      // an intro, so spread them evenly between 0:00 and that line.
      final b = starts[q]!, parts = q - k + 1;
      for (var x = k; x < q; x++) {
        out[x] = b * (x - k + 1) / parts;
      }
    } else {
      for (var x = k; x < q; x++) {
        out[x] = x == 0 ? 0 : out[x - 1] + singTime(x - 1);
      }
    }
    k = q;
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
