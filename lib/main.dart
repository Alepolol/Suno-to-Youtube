import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/pro_status.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProStatus.instance.load();
  runApp(const SunoToYouTubeApp());
}
