/// One line of lyrics and when it shows on screen (in seconds).
class LyricLine {
  const LyricLine({required this.text, required this.start, required this.end});

  final String text;
  final double start;
  final double end;

  LyricLine copyWith({String? text, double? start, double? end}) => LyricLine(
        text: text ?? this.text,
        start: start ?? this.start,
        end: end ?? this.end,
      );
}
