/// Colours for the lyrics and the wave. Colours are 0xRRGGBB.
class ColorTheme {
  const ColorTheme(
    this.id,
    this.label, {
    required this.text,
    required this.accent,
    required this.waveStart,
    int? waveEnd,
  }) : waveEnd = waveEnd ?? waveStart;

  final String id;
  final String label;

  /// Main lyric text colour.
  final int text;

  /// Glow, box edge, gradient end and karaoke highlight.
  final int accent;

  /// The wave fades from [waveStart] (left) to [waveEnd] (right).
  final int waveStart;
  final int waveEnd;

  bool get waveIsGradient => waveStart != waveEnd;

  @override
  bool operator ==(Object other) => other is ColorTheme && other.id == id;

  @override
  int get hashCode => id.hashCode;

  static const all = [
    ColorTheme('white', 'Classic', text: 0xFFFFFF, accent: 0xFFD54F, waveStart: 0xFFFFFF),
    ColorTheme('suno', 'Ember Red', text: 0xFFFFFF, accent: 0xFF7A00, waveStart: 0xFF7A00, waveEnd: 0xFF0033),
    ColorTheme('sunset', 'Sunset', text: 0xFFF3E0, accent: 0xFF4081, waveStart: 0xFF4081, waveEnd: 0xFFAB40),
    ColorTheme('ocean', 'Ocean', text: 0xFFFFFF, accent: 0x18FFFF, waveStart: 0x18FFFF, waveEnd: 0x2979FF),
    ColorTheme('neon', 'Neon', text: 0xFFFFFF, accent: 0x76FF03, waveStart: 0x76FF03, waveEnd: 0x00E5FF),
    ColorTheme('gold', 'Gold', text: 0xFFF8E1, accent: 0xFFC400, waveStart: 0xFFD740, waveEnd: 0xFF9100),
    ColorTheme('candy', 'Candy', text: 0xFFFFFF, accent: 0xEA80FC, waveStart: 0xFF80AB, waveEnd: 0x8C9EFF),
    ColorTheme('mono', 'Ink', text: 0x111111, accent: 0xFFFFFF, waveStart: 0xFFFFFF),
    ColorTheme('retro', 'Retro', text: 0xFFFFFF, accent: 0xFF2E93, waveStart: 0x00F0FF, waveEnd: 0xFF2E93),
    ColorTheme('forest', 'Forest', text: 0xF1F8E9, accent: 0x9CCC65, waveStart: 0xC5E1A5, waveEnd: 0x2E7D32),
    ColorTheme('fire', 'Fire', text: 0xFFFDE7, accent: 0xFF3D00, waveStart: 0xFFEA00, waveEnd: 0xD50000),
  ];

  static ColorTheme byId(String id) => all.firstWhere((t) => t.id == id, orElse: () => all.first);
}
