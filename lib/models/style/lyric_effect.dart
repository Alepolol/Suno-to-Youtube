/// How the lyric text stands out from the picture behind it.
enum LyricEffect {
  shadow('Shadow'),
  outline('Outline'),
  glow('Glow'),
  box('Box'),
  gradient('Gradient');

  const LyricEffect(this.label);
  final String label;
}
