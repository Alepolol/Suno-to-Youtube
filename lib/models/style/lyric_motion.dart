/// How each lyric line appears and leaves.
enum LyricMotion {
  none('Still'),
  fade('Fade'),
  slideUp('Slide up'),
  pop('Pop'),
  typewriter('Type'),
  karaoke('Karaoke'),
  kinetic('Word by word');

  const LyricMotion(this.label);
  final String label;
}
