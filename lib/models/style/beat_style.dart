/// How the picture moves with the beat (Pro). Same names as the web.
///   pulse: the picture jumps a little bigger on each kick
///   flash: a quick bright flash on each snare or clap
///   both:  pulse and flash together (the default)
///   shake: the picture jolts on each kick
/// Every style also gets a big hit when the song drops.
enum BeatStyle {
  pulse('Pulse'),
  flash('Flash'),
  both('Pulse + flash'),
  shake('Shake');

  const BeatStyle(this.label);
  final String label;

  bool get pulses => this == pulse || this == both;
  bool get flashes => this == flash || this == both;

  /// Reads a saved name back; null (off) if it's missing or unknown.
  static BeatStyle? fromName(String? name) {
    for (final b in values) {
      if (b.name == name) return b;
    }
    return null;
  }
}
