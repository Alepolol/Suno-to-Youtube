import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:material_ui/material_ui.dart';

import 'pro_status.dart';
import 'usage.dart';

/// One way to pay for Pro, e.g. monthly or yearly. Prices come from
/// Google Play (set in Play Console), never hard-coded in the app.
class ProPlan {
  const ProPlan({required this.details, required this.basePlanId, required this.period});
  final GooglePlayProductDetails details;
  final String basePlanId;

  /// "P1M" = monthly, "P1Y" = yearly.
  final String period;

  String get price => details.price;
  bool get isYearly => period.contains('Y');
  String get label => isYearly ? 'Yearly' : 'Monthly';
  String get perText => isYearly ? '/ year' : '/ month';
}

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
    final found = <ProPlan>[];
    for (final p in res.productDetails.whereType<GooglePlayProductDetails>()) {
      final i = p.subscriptionIndex;
      final offers = p.productDetails.subscriptionOfferDetails;
      if (i == null || offers == null) continue;
      final offer = offers[i];
      if (offer.offerId != null) continue; // skip special promo offers for now
      final period = offer.pricingPhases.last.billingPeriod;
      found.add(ProPlan(details: p, basePlanId: offer.basePlanId, period: period));
    }
    // Monthly first, then yearly.
    found.sort((a, b) => a.isYearly ? 1 : (b.isYearly ? -1 : 0));
    plans = found;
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
    Usage.purchaseStarted(plan.period);
    final param = GooglePlayPurchaseParam(
      productDetails: plan.details,
      offerToken: plan.details.offerToken,
    );
    try {
      await _iap.buyNonConsumable(purchaseParam: param);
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
          if (p.status == PurchaseStatus.purchased) Usage.purchaseDone();
          await ProStatus.instance.setPaid(true);
          Usage.setPro(true);
          buying = false;
        case PurchaseStatus.error:
          error = p.error?.message ?? 'Purchase failed.';
          Usage.purchaseFailed();
          buying = false;
        case PurchaseStatus.canceled:
          Usage.purchaseCancelled();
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
