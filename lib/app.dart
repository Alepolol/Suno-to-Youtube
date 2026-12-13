import 'package:material_ui/material_ui.dart';

import 'screens/wizard_screen.dart';
import 'theme/brand.dart';

/// The app shell: brand colours and the first screen.
class SunoToYouTubeApp extends StatelessWidget {
  const SunoToYouTubeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Suno to YouTube',
      debugShowCheckedModeBanner: false,
      theme: Brand.theme(),
      home: const WizardScreen(),
    );
  }
}
