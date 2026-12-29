import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Free users get ONE album video, ever. After that Album mode needs Pro.
///
/// It only counts once an album has actually been made: a failed or
/// cancelled render leaves the free album unused. Pro users and founders
/// are never limited. Like the other free counts, it lives on the phone
/// only, so clearing the app's data resets it.
class FreeAlbum extends ChangeNotifier {
  FreeAlbum._();
  static final instance = FreeAlbum._();

  static const _usedKey = 'free_album_used';

  bool _used = false;

  /// True once this phone has made its free album.
  bool get used => _used;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _used = prefs.getBool(_usedKey) ?? false;
    notifyListeners();
  }

  /// Can this user make an album right now?
  bool allowed({required bool isPro}) => isPro || !_used;

  /// Call after an album video was made successfully by a free user.
  Future<void> recordMade() async {
    if (_used) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_usedKey, true);
    _used = true;
    notifyListeners();
  }

  /// Called after every render. Spends the free album only when a free
  /// user's album was made successfully. A failed or cancelled album, a
  /// single song, or a Pro user changes nothing.
  Future<void> afterRender({required bool album, required bool isPro, required bool success}) async {
    if (album && !isPro && success) await recordMade();
  }

  /// Short note under the Album switch for free users.
  String get status => _used ? 'Album mode is part of Pro' : '1 free album to try';

  /// Preview builds only: give the free album back, for testing.
  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_usedKey);
    _used = false;
    notifyListeners();
  }
}
