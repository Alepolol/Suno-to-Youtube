import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/edition.dart';

/// True only in preview builds (the v2 branch). Lets you unlock Pro for
/// testing without paying. Real builds from main never have this on.
const kPreviewBuild = bool.fromEnvironment('PREVIEW');

/// Whether this user has Pro. Screens listen to it and update instantly.
///
/// Who sets it: Google Play billing (see BillingService). The last known
/// answer is remembered on the phone so Pro still works offline until
/// Play can be asked again. Preview builds also have a test switch.
class ProStatus extends ChangeNotifier {
  ProStatus._();
  static final instance = ProStatus._();

  static const _cachedKey = 'pro_cached';
  static const _previewKey = 'preview_pro';

  bool _paid = false;
  bool _preview = false;

  /// Testers get Pro free while kTesterEdition is on (see config/edition.dart).
  /// Preview builds skip that, so the free tier can be tried there (use the
  /// preview unlock button on the Pro screen to switch Pro on).
  bool get isPro => (kTesterEdition && !kPreviewBuild) || _paid || _preview;

  /// Call once at app start, before billing checks with Google Play.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _paid = prefs.getBool(_cachedKey) ?? false;
    if (kPreviewBuild) _preview = prefs.getBool(_previewKey) ?? false;
    notifyListeners();
  }

  /// Called by billing with the latest answer from Google Play.
  Future<void> setPaid(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_cachedKey, value);
    if (_paid == value) return;
    _paid = value;
    notifyListeners();
  }

  /// Preview builds only: flip test Pro on/off and remember it.
  Future<void> setPreviewPro(bool value) async {
    if (!kPreviewBuild) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_previewKey, value);
    _preview = value;
    notifyListeners();
  }

  bool get previewOn => _preview;
}
