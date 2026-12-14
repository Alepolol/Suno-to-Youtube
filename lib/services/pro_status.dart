import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// True only in preview builds (the v2 branch). Lets you unlock Pro for
/// testing without paying. Real builds from main never have this on.
const kPreviewBuild = bool.fromEnvironment('PREVIEW');

/// Whether this user has Pro. Screens listen to it and update instantly.
///
/// Who sets it: in preview builds, the "Unlock for testing" button.
/// Once billing is wired in, Google Play purchases set it.
class ProStatus extends ChangeNotifier {
  ProStatus._();
  static final instance = ProStatus._();

  static const _previewKey = 'preview_pro';

  bool _isPro = false;
  bool get isPro => _isPro;

  /// Call once at app start.
  Future<void> load() async {
    if (kPreviewBuild) {
      final prefs = await SharedPreferences.getInstance();
      _isPro = prefs.getBool(_previewKey) ?? false;
      notifyListeners();
    }
  }

  /// Used by billing (and by the preview unlock button).
  void setPro(bool value) {
    if (_isPro == value) return;
    _isPro = value;
    notifyListeners();
  }

  /// Preview builds only: flip Pro on/off and remember it.
  Future<void> setPreviewPro(bool value) async {
    if (!kPreviewBuild) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_previewKey, value);
    setPro(value);
  }
}
