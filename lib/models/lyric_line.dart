/// One line of lyrics and when it shows on screen (in seconds).
class LyricLine {
  const LyricLine({required this.text, required this.start, required this.end, this.words});

  final String text;
  final double start;
  final double end;

  /// When each word is sung, in seconds after [start], one entry per word
  /// (words split on spaces). Null entries = that word wasn't heard
  /// clearly. The whole list is null for lines timed by tapping.
  /// Kept relative to [start] so moving a line moves its words too.
  final List<double?>? words;

  LyricLine copyWith({String? text, double? start, double? end}) => LyricLine(
        text: text ?? this.text,
        start: start ?? this.start,
        end: end ?? this.end,
        words: words,
      );
}
