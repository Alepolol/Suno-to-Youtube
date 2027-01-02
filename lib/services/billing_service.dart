import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:material_ui/material_ui.dart';

import 'play_ownership.dart';
import 'play_problem.dart';
import 'pro_plan.dart';
import 'pro_status.dart';
import 'step_counter.dart';

/// Talks to Google Play: loads the Pro plans, buys, and restores.
///
/// Setup needed in Play Console: a subscription with product ID
/// [productId] and two base plans (e.g. "monthly" and "yearly"), and a
/// one-time product with ID [lifetimeId] for lifetime Pro. If the lifetime
/// product isn't set up (or isn't active), the app just shows the two plans.
///
/// Risk to know: purchases are checked on the phone only, with no server
/// double-checking them with Google. Fine to start; a determined person
/// with a hacked app could fake Pro. A small server can be added later.
class BillingService extends ChangeNotifier {
  BillingService._();
  static final instance = BillingService._();

  static const productId = 'suno_pro';

  /// Lifetime Pro: a one-time product, paid once, never expires.
  static const lifetimeId = 'suno_pro_lifetime';

  static bool _isPro(String id) => id == productId || id == lifetimeId;

  late final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool available = false;
  bool loading = true;
  bool buying = false;

  /// What went wrong with the last purchase, in plain words, or null.
  String? error;

  /// Google's own reason for [error], shown small under it.
  String? errorDetail;

  /// Why the plans couldn't be shown (no Play, no plans, an error), or null.
  PlayProblem? loadProblem;
  List<ProPlan> plans = const [];

  /// A calm message under the buttons (not an error), or null.
  String? note;

  /// Call at app start, and again when the Pro screen opens. If Google Play
  /// couldn't be reached last time (e.g. no internet), this tries again, so
  /// people don't have to restart the app to be able to buy.
  Future<void> init() async {
    if (_starting || plans.isNotEmpty) return;
    _starting = true;
    loading = true;
    loadProblem = null;
    notifyListeners();
    try {
      await _connect();
    } catch (e) {
      // Play is unreachable. The Pro screen says why and can try again.
      loadProblem = PlayProblem.fromError(e);
    } finally {
      _starting = false;
      loading = false;
      notifyListeners();
    }
  }

  bool _starting = false;

  Future<void> _connect() async {
    available = await _iap.isAvailable();
    if (!available) {
      loadProblem = PlayProblem.notAvailable;
      return;
    }
    _sub ??= _iap.purchaseStream.listen(onPurchases, onError: (Object e) {
      _setError(PlayProblem.fromError(e));
      buying = false;
      notifyListeners();
    });
    await _loadPlans();
    await refresh();
  }

  Future<void> _loadPlans() async {
    final res = await _iap.queryProductDetails({productId, lifetimeId});
    plans = plansFromPlay(res.productDetails.whereType<GooglePlayProductDetails>());
    loading = false;
    loadProblem = plansProblem(res, plans);
    notifyListeners();
  }

  /// Why no plans can be shown, from Google's answer (null when there are plans).
  @visibleForTesting
  static PlayProblem? plansProblem(ProductDetailsResponse res, List<ProPlan> plans) {
    if (plans.isNotEmpty) return null;
    if (res.error != null) return PlayProblem.fromError(res.error);
    return PlayProblem.noPlans(productId);
  }

  void _setError(PlayProblem p) {
    error = p.plain;
    errorDetail = p.detail;
  }

  /// Asks Google Play what this account owns right now (subscription and
  /// lifetime Pro), and switches Pro on or off ONLY when Play gives a clear
  /// answer. Offline, a
  /// slow Play Store or an error keeps the last known status, so a paying
  /// user never loses Pro for a moment.
  ///
  /// Returns Play's answer (see [ownsProduct]).
  Future<bool?> refresh() async {
    // Also replays the purchases through [onPurchases], which confirms
    // ("completes") any that weren't yet, so Google never refunds them.
    _iap.restorePurchases().ignore();
    bool? owns;
    bool? forever;
    try {
      final android = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      // Lists both subscriptions and one-time products.
      final res = await android.queryPastPurchases();
      owns = ownsProduct(error: res.error, owned: res.pastPurchases, productId: productId);
      forever = ownsProduct(error: res.error, owned: res.pastPurchases, productId: lifetimeId);
    } catch (_) {
      owns = null;
      forever = null;
    }
    await applyOwnership(owns, lifetime: forever);
    if (owns == null || forever == null) return null;
    return owns || forever;
  }

  /// Pro on for true, off for false, unchanged for null (no clear answer).
  /// The subscription and lifetime Pro are checked separately, so a
  /// subscription ending never switches lifetime Pro off.
  @visibleForTesting
  Future<void> applyOwnership(bool? owns, {bool? lifetime}) async {
    if (owns != null) await ProStatus.instance.setPaid(owns);
    if (lifetime != null) await ProStatus.instance.setLifetime(lifetime);
  }

  /// The "Restore purchase" button: checks again and says what it found.
  Future<void> restore() async {
    error = null;
    errorDetail = null;
    note = 'Checking with Google Play...';
    notifyListeners();
    final owns = await refresh();
    note = switch (owns) {
      true => null,
      false => 'No Pro purchase found on this Google account.',
      null => 'Couldn\'t reach Google Play. Check your internet and try again.',
    };
    notifyListeners();
  }

  Future<void> buy(ProPlan plan) async {
    error = null;
    errorDetail = null;
    note = null;
    buying = true;
    notifyListeners();
    final param = GooglePlayPurchaseParam(
      productDetails: plan.details,
      offerToken: plan.details.offerToken,
    );
    try {
      final opened = await _iap.buyNonConsumable(purchaseParam: param);
      if (opened) StepCounter.instance.countOnce(CountedStep.checkout);
      if (!opened) {
        // E.g. the launch offer ended while this screen was open. Get the
        // current prices, so the next try works.
        buying = false;
        await _loadPlans();
        error = 'Google Play couldn\'t open the checkout. Prices are refreshed, please try again.';
        notifyListeners();
      }
    } catch (e) {
      _setError(PlayProblem.fromError(e));
      buying = false;
      notifyListeners();
    }
  }

  /// Handles Google Play's answers: bought, cancelled, failed or pending.
  @visibleForTesting
  Future<void> onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      // When someone closes the checkout, or it fails, Google Play sends the
      // answer with an EMPTY product ID. Don't skip those, or the Subscribe
      // button stays stuck on "Opening Google Play...".
      if (p.productID.isNotEmpty && !_isPro(p.productID)) continue;
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          buying = false;
          // A new purchase, not one Google replays (those say "restored").
          if (p.status == PurchaseStatus.purchased && _isPro(p.productID)) StepCounter.instance.count(CountedStep.purchase);
          // Only a real Pro purchase unlocks Pro.
          if (p.productID == lifetimeId) {
            await ProStatus.instance.setLifetime(true);
          } else if (p.productID == productId) {
            await ProStatus.instance.setPaid(true);
          }
        case PurchaseStatus.error:
          _setError(PlayProblem.fromError(p.error ?? 'Purchase failed.'));
          buying = false;
        case PurchaseStatus.canceled:
          buying = false;
        case PurchaseStatus.pending:
          // E.g. paying by cash at a shop: Pro turns on once it clears.
          buying = false;
          note = 'Payment is pending. Pro turns on once Google Play confirms it.';
      }
      // Google refunds purchases that are never "completed", so always do it.
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
