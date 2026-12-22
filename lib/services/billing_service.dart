import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:material_ui/material_ui.dart';

import 'pro_plan.dart';
import 'pro_status.dart';

/// Talks to Google Play: loads the Pro plans, buys, and restores.
///
/// Setup needed in Play Console: a subscription with product ID
/// [productId] and two base plans (e.g. "monthly" and "yearly").
///
/// Risk to know: purchases are checked on the phone only, with no server
/// double-checking them with Google. Fine to start; a determined person
/// with a hacked app could fake Pro. A small server can be added later.
class BillingService extends ChangeNotifier {
  BillingService._();
  static final instance = BillingService._();

  static const productId = 'suno_pro';

  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool available = false;
  bool loading = true;
  bool buying = false;
  String? error;
  List<ProPlan> plans = const [];

  /// Call once at app start.
  Future<void> init() async {
    available = await _iap.isAvailable();
    if (!available) {
      loading = false;
      notifyListeners();
      return;
    }
    _sub = _iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
      error = '$e';
      buying = false;
      notifyListeners();
    });
    await _loadPlans();
    await refresh();
  }

  Future<void> _loadPlans() async {
    final res = await _iap.queryProductDetails({productId});
    plans = plansFromPlay(res.productDetails.whereType<GooglePlayProductDetails>());
    loading = false;
    if (res.error != null) error = res.error!.message;
    notifyListeners();
  }

  /// Asks Google Play which subscriptions this account owns right now.
  /// If none come back shortly, Pro is turned off (e.g. it was cancelled).
  /// Only when Play was reachable (plans loaded), so being offline never
  /// takes Pro away from a paying user.
  Future<void> refresh() async {
    _sawActive = false;
    await _iap.restorePurchases();
    await Future<void>.delayed(const Duration(seconds: 3));
    if (!_sawActive && plans.isNotEmpty) await ProStatus.instance.setPaid(false);
  }

  bool _sawActive = false;

  Future<void> buy(ProPlan plan) async {
    error = null;
    buying = true;
    notifyListeners();
    final param = GooglePlayPurchaseParam(
      productDetails: plan.details,
      offerToken: plan.details.offerToken,
    );
    try {
      final opened = await _iap.buyNonConsumable(purchaseParam: param);
      if (!opened) {
        // E.g. the launch offer ended while this screen was open. Get the
        // current prices, so the next try works.
        buying = false;
        await _loadPlans();
        error = 'Google Play couldn\'t open the checkout. Prices are refreshed, please try again.';
        notifyListeners();
      }
    } catch (e) {
      error = '$e';
      buying = false;
      notifyListeners();
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID != productId) continue;
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _sawActive = true;
          await ProStatus.instance.setPaid(true);
          buying = false;
        case PurchaseStatus.error:
          error = p.error?.message ?? 'Purchase failed.';
          buying = false;
        case PurchaseStatus.canceled:
          buying = false;
        case PurchaseStatus.pending:
          break; // e.g. paying by cash at a shop: wait for it to clear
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
