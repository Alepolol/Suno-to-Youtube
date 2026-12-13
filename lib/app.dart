import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';

/// The app shell: colours, fonts and the first screen.
class SunoToYouTubeApp extends StatelessWidget {
  const SunoToYouTubeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Suno to YouTube',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF3D3D),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
