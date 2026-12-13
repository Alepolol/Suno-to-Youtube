import 'package:material_ui/material_ui.dart';

/// All the app's colours in one place: Suno orange, YouTube red, black.
class Brand {
  static const sunoOrange = Color(0xFFFF7A00);
  static const youtubeRed = Color(0xFFFF0033);
  static const black = Color(0xFF0A0A0A);
  static const card = Color(0xFF161616);
  static const cardBorder = Color(0xFF2A2A2A);
  static const muted = Color(0xFF9A9A9A);

  /// The signature orange-to-red sweep used on buttons and highlights.
  static const gradient = LinearGradient(
    colors: [sunoOrange, youtubeRed],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Soft glow at the top of every screen.
  static const backgroundGlow = RadialGradient(
    center: Alignment(0, -1.1),
    radius: 1.2,
    colors: [Color(0x55FF4A00), Color(0x00000000)],
  );

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: sunoOrange,
      brightness: Brightness.dark,
    ).copyWith(
      primary: sunoOrange,
      secondary: youtubeRed,
      surface: card,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: black,
      useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: sunoOrange, width: 1.5),
        ),
      ),
    );
  }
}

/// Paints any text (or icon) with the orange-to-red gradient.
class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => Brand.gradient.createShader(bounds),
      child: Text(text, style: style),
    );
  }
}
