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

  /// Remembers a lifetime (one-time) Pro purchase, kept apart from the
  /// subscription so a subscription ending never turns lifetime Pro off.
  static const _lifetimeKey = 'pro_lifetime';
  static const _previewKey = 'preview_pro';

  /// Founding testers keep Pro for life (see [isFounder]).
  static const _founderKey = 'founding_tester';

  /// Saved on every phone that saw the tester "Surprise!" sheet, which only
  /// tester builds ever show. So it proves the phone ran a tester build.
  static const _testerSheetKey = 'tester_thanks_seen_v1';

  /// Set the first time a phone opens v1.4.1 or newer (the launch version).
  static const _launchCheckKey = 'launch_check_v1';

  /// The code that unlocks founder Pro on a new phone or after a reinstall.
  /// Compared without spaces/dashes and ignoring case.
  static const founderCode = 'OPTIMIST-FOUNDER-67';

  bool _paid = false;
  bool _lifetime = false;
  bool _preview = false;
  bool _founder = false;

  /// A founding tester: used the app before launch, so Pro is free for life.
  bool get isFounder => _founder;

  /// Testers get Pro free while kTesterEdition is on (see config/edition.dart).
  /// Preview builds skip that, so the free tier can be tried there (use the
  /// preview unlock button on the Pro screen to switch Pro on).
  bool get isPro => (kTesterEdition && !kPreviewBuild) || _founder || _paid || _lifetime || _preview;

  /// Bought lifetime Pro on Google Play: paid once, never expires.
  bool get hasLifetime => _lifetime;

  /// Pro only through a monthly or yearly subscription, so switching to
  /// lifetime is worth offering.
  bool get isSubscriberOnly => _paid && !_lifetime && !_founder && !(kTesterEdition && !kPreviewBuild);

  /// Call once at app start, before billing checks with Google Play.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _paid = prefs.getBool(_cachedKey) ?? false;
    _lifetime = prefs.getBool(_lifetimeKey) ?? false;
    // Anyone opening a tester build becomes a founder, and so does anyone
    // who already saw the tester sheet. Kept forever once set.
    if (kTesterEdition && !kPreviewBuild) await prefs.setBool(_founderKey, true);
    _founder = (prefs.getBool(_founderKey) ?? false) || (prefs.getBool(_testerSheetKey) ?? false);
    if (await _usedBeforeLaunch(prefs)) _founder = true;
    if (_founder) await prefs.setBool(_founderKey, true);
    if (kPreviewBuild) _preview = prefs.getBool(_previewKey) ?? false;
    notifyListeners();
  }

  /// Checked once per phone. If the app already has saved data the first
  /// time this version opens, the phone used it before launch, so its owner
  /// keeps Pro (we promised that to everyone who joined early). A fresh
  /// install has nothing saved yet, so new users are never caught by this.
  Future<bool> _usedBeforeLaunch(SharedPreferences prefs) async {
    if (kPreviewBuild || prefs.containsKey(_launchCheckKey)) return false;
    final used = prefs.getKeys().isNotEmpty;
    await prefs.setBool(_launchCheckKey, true);
    return used;
  }

  /// Called by billing with the latest answer from Google Play.
  Future<void> setPaid(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_cachedKey, value);
    if (_paid == value) return;
    _paid = value;
    notifyListeners();
  }

  /// Called by billing with Google Play's latest answer on lifetime Pro.
  /// Off only when Play clearly says it isn't owned (e.g. refunded).
  Future<void> setLifetime(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lifetimeKey, value);
    if (_lifetime == value) return;
    _lifetime = value;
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

  /// Unlocks founder Pro with the founder code. True if the code was right.
  Future<bool> redeemFounderCode(String code) async {
    String norm(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (norm(code) != norm(founderCode)) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_founderKey, true);
    _founder = true;
    notifyListeners();
    return true;
  }
}
