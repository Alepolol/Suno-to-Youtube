import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'config/licences.dart';
import 'services/background_render.dart';
import 'services/billing_service.dart';
import 'services/pro_status.dart';
import 'services/pro_trial.dart';
import 'services/free_album.dart';
import 'services/step_counter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StepCounter.instance.appOpened(); // anonymous counter, before anything is saved
  await ProStatus.instance.load(); // last known Pro status, works offline
  await ProTrial.instance.load(); // free users' free Pro videos
  await FreeAlbum.instance.load(); // free users' one free album
  BackgroundRender.init();
  registerLicences(); // shown in About > Open source licences
  runApp(const SunoToYouTubeApp());
  // Check with Google Play in the background; doesn't slow down startup.
  BillingService.instance.init();
}
