import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/background_render.dart';
import 'services/billing_service.dart';
import 'services/pro_status.dart';
import 'services/pro_trial.dart';
import 'services/usage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProStatus.instance.load(); // last known Pro status, works offline
  await ProTrial.instance.load(); // free users' free Pro videos
  BackgroundRender.init();
  runApp(const SunoToYouTubeApp());
  // Check with Google Play in the background; doesn't slow down startup.
  BillingService.instance.init();
  // Usage counter: starts in the background, never delays the app.
  Usage.init(pro: ProStatus.instance.isPro).ignore();
}
