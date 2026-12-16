/// The lyric typefaces. Each one is a font file bundled in assets/fonts.
enum LyricFont {
  clean('Clean', 'Poppins', 1.0),
  poster('Poster', 'BebasNeue', 1.3, upper: true),
  bold('Bold', 'Anton', 1.1, upper: true),
  script('Script', 'Pacifico', 1.05),
  marker('Marker', 'PermanentMarker', 1.0),
  comic('Comic', 'Bangers', 1.2, upper: true),
  retro('Retro', 'Righteous', 1.05),
  typewriter('Typewriter', 'SpecialElite', 1.1),
  serif('Serif', 'DMSerifDisplay', 1.1),
  // Added Dec 2026 (new ones go at the END so saved styles keep working).
  neon('Neon', 'Monoton', 0.75, upper: true),
  groovy('Groovy', 'Lobster', 1.05),
  pixel('Pixel', 'PressStart2P', 0.62),
  elegant('Elegant', 'AbrilFatface', 1.0),
  street('Street', 'Bungee', 0.85, upper: true),
  playful('Playful', 'LilitaOne', 1.1),
  brush('Brush', 'CaveatBrush', 1.2),
  chunky('Chunky', 'RubikMonoOne', 0.78, upper: true);

  const LyricFont(this.label, this.family, this.scale, {this.upper = false});

  /// Name shown in the app.
  final String label;

  /// Font family name as registered in pubspec.yaml.
  final String family;

  /// Some fonts look small at the same size (narrow ones), so they get a boost.
  final double scale;

  /// Poster-style fonts read best in capitals.
  final bool upper;
}
