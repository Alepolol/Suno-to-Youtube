import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// One way to pay for Pro: monthly or yearly. Prices come from Google Play
/// (set in Play Console), never hard-coded in the app.
///
/// If a launch offer is running, [introPrice] is what the first month or
/// year costs. [price] is always the normal price it renews at.
class ProPlan {
  const ProPlan({
    required this.details,
    required this.period,
    required this.price,
    required this.priceMicros,
    this.introPrice,
    this.introMicros,
    this.offerId,
  });

  /// What Google Play needs to open the right checkout.
  final GooglePlayProductDetails details;

  /// "P1M" = monthly, "P1Y" = yearly.
  final String period;

  /// The normal price, e.g. "RM50.00", and the same in millionths.
  final String price;
  final int priceMicros;

  /// The first-period price while an offer is running, or null.
  final String? introPrice;
  final int? introMicros;

  /// The offer's ID in Play Console, e.g. "launch-50".
  final String? offerId;

  bool get isYearly => period.contains('Y');
  String get label => isYearly ? 'Yearly' : 'Monthly';
  String get perText => isYearly ? '/year' : '/month';
  bool get hasOffer => introPrice != null;

  /// Offers whose ID starts with "launch" are labelled as the launch offer.
  /// It ends when you deactivate it in Play Console, not by itself.
  bool get isLaunchOffer => hasOffer && (offerId?.startsWith('launch') ?? false);

  /// How much the offer takes off the normal price. Rounded down, so the
  /// app never promises more than the real discount.
  int get offerPercent => hasOffer ? (priceMicros - introMicros!) * 100 ~/ priceMicros : 0;

  /// What is paid first, and what it renews at while an offer runs.
  String get firstLine => hasOffer ? '$introPrice first ${isYearly ? 'year' : 'month'}' : '$price$perText';
  String? get thenLine => hasOffer ? 'then $price$perText' : null;

  /// The whole deal in one sentence, so nobody is surprised when it renews.
  String get terms => hasOffer ? '$firstLine, $thenLine' : firstLine;
}

/// Turns Google Play's list into the plans we show: one per base plan,
/// using its launch offer when there is one this person can have.
///
/// Google only lists a "new customer" offer to people who qualify, so when
/// it isn't in the list we simply show the normal price.
List<ProPlan> plansFromPlay(Iterable<GooglePlayProductDetails> products) {
  final best = <String, ProPlan>{}; // base plan ID -> plan
  for (final p in products) {
    final i = p.subscriptionIndex;
    final all = p.productDetails.subscriptionOfferDetails;
    if (i == null || all == null) continue;
    final plan = _read(p, all[i]);
    if (plan == null) continue;
    final id = all[i].basePlanId;
    final now = best[id];
    if (now == null || _firstPay(plan) < _firstPay(now)) best[id] = plan;
  }
  // Monthly first, then yearly.
  return best.values.toList()..sort((a, b) => (a.isYearly ? 1 : 0) - (b.isYearly ? 1 : 0));
}

int _firstPay(ProPlan p) => p.introMicros ?? p.priceMicros;

/// Reads one entry. Returns null for offers we can't describe honestly on
/// the card (free trials, several steps): those people see the normal price.
ProPlan? _read(GooglePlayProductDetails details, SubscriptionOfferDetailsWrapper offer) {
  final steps = offer.pricingPhases;
  if (steps.isEmpty) return null;
  final normal = steps.last;
  if (offer.offerId == null) {
    return ProPlan(
      details: details,
      period: normal.billingPeriod,
      price: normal.formattedPrice,
      priceMicros: normal.priceAmountMicros,
    );
  }
  final intro = steps.first;
  final simple = steps.length == 2 &&
      intro.billingPeriod == normal.billingPeriod &&
      intro.billingCycleCount == 1 &&
      intro.priceAmountMicros > 0 &&
      intro.priceAmountMicros < normal.priceAmountMicros;
  if (!simple) return null;
  return ProPlan(
    details: details,
    period: normal.billingPeriod,
    price: normal.formattedPrice,
    priceMicros: normal.priceAmountMicros,
    introPrice: intro.formattedPrice,
    introMicros: intro.priceAmountMicros,
    offerId: offer.offerId,
  );
}
