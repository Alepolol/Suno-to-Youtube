import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/config/edition.dart';
import 'package:suno_to_youtube/screens/pro/plan_picker.dart';
import 'package:suno_to_youtube/services/billing_service.dart';
import 'package:suno_to_youtube/services/pro_plan.dart';
import 'package:suno_to_youtube/theme/brand.dart';

PricingPhaseWrapper step(num rm, String period, {int cycles = 0}) => PricingPhaseWrapper(
      billingCycleCount: cycles,
      billingPeriod: period,
      formattedPrice: rm == 0 ? 'Free' : 'RM${rm.toStringAsFixed(2)}',
      priceAmountMicros: (rm * 1000000).round(),
      priceCurrencyCode: 'MYR',
      recurrenceMode: cycles == 0 ? RecurrenceMode.infiniteRecurring : RecurrenceMode.finiteRecurring,
    );

SubscriptionOfferDetailsWrapper entry(String plan, List<PricingPhaseWrapper> steps, {String? offer}) =>
    SubscriptionOfferDetailsWrapper(
      basePlanId: plan,
      offerId: offer,
      offerTags: const [],
      offerIdToken: '$plan/${offer ?? 'base'}',
      pricingPhases: steps,
    );

final monthly = entry('monthly', [step(5, 'P1M')]);
final yearly = entry('yearly', [step(50, 'P1Y')]);
final launch = entry('yearly', [step(25, 'P1Y', cycles: 1), step(50, 'P1Y')], offer: 'launch-50');

List<ProPlan> plans(List<SubscriptionOfferDetailsWrapper> entries) =>
    plansFromPlay(GooglePlayProductDetails.fromProductDetails(ProductDetailsWrapper(
      description: '',
      name: 'OptiRender Pro',
      productId: BillingService.productId,
      productType: ProductType.subs,
      title: 'OptiRender Pro',
      subscriptionOfferDetails: entries,
    )));

void main() {
  test('no offer: normal prices, monthly first', () {
    final p = plans([yearly, monthly]);
    expect(p.map((e) => e.terms), ['RM5.00/month', 'RM50.00/year']);
    expect(p.any((e) => e.hasOffer), isFalse);
  });

  test('launch offer replaces the yearly plan and buys with its own token', () {
    for (final order in [[launch, yearly, monthly], [monthly, yearly, launch]]) {
      final p = plans(order);
      expect(p.length, 2);
      expect(p[0].details.offerToken, 'monthly/base');
      expect(p[1].terms, 'RM25.00 first year, then RM50.00/year');
      expect(p[1].offerPercent, 50);
      expect(p[1].details.offerToken, 'yearly/launch-50');
    }
  });

  test('free trials and multi-step offers fall back to the normal price', () {
    final trial = entry('yearly', [step(0, 'P1W', cycles: 1), step(50, 'P1Y')], offer: 'trial');
    final steps = entry('yearly', [step(0, 'P1W', cycles: 1), step(25, 'P1Y', cycles: 1), step(50, 'P1Y')], offer: 'x');
    final twoYears = entry('yearly', [step(25, 'P1Y', cycles: 2), step(50, 'P1Y')], offer: 'y');
    for (final odd in [trial, steps, twoYears]) {
      final p = plans([odd, yearly, monthly]);
      expect(p[1].details.offerToken, 'yearly/base');
      expect(p[1].terms, 'RM50.00/year');
    }
  });

  test('only offers named launch... are called a launch offer', () {
    expect(plans([launch]).single.isLaunchOffer, isTrue);
    final raya = entry('yearly', [step(25, 'P1Y', cycles: 1), step(50, 'P1Y')], offer: 'raya-50');
    expect(plans([raya]).single.isLaunchOffer, isFalse);
    expect(plans([yearly]).single.isLaunchOffer, isFalse);
  });

  test('the discount is never rounded up', () {
    final p = plans([entry('yearly', [step(25.30, 'P1Y', cycles: 1), step(50, 'P1Y')], offer: 'o')]);
    expect(p.single.offerPercent, 49);
  });

  for (final width in [320.0, 411.0]) {
    testWidgets('upgrade screen spells out the renewal price at ${width}px', (t) async {
      t.view.physicalSize = Size(width * 2, 1600);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final billing = BillingService.instance
        ..available = true
        ..loading = false;
      Future<void> show(List<SubscriptionOfferDetailsWrapper> e) async {
        billing.plans = plans(e);
        await t.pumpWidget(MaterialApp(
          theme: Brand.theme(),
          home: Scaffold(body: Padding(padding: const EdgeInsets.all(20), child: PlanPicker(key: UniqueKey()))),
        ));
      }

      await show([launch, yearly, monthly]);
      if (kTesterEdition) {
        // Testers have Pro: no price or Subscribe button anywhere.
        expect(find.textContaining('RM'), findsNothing);
        expect(find.text('Subscribe'), findsNothing);
        expect(find.textContaining('You have Pro'), findsOneWidget);
        return;
      }
      expect(find.text('RM25.00 first year'), findsOneWidget);
      expect(find.text('then RM50.00/year'), findsOneWidget);
      expect(find.text('50% off'), findsOneWidget);
      expect(find.text('Launch offer, limited time'), findsOneWidget);
      expect(find.textContaining('Launch offer for new subscribers'), findsOneWidget);
      expect(find.textContaining('Renews automatically until you cancel'), findsOneWidget);
      await t.tap(find.text('Monthly'));
      await t.pump();
      expect(find.textContaining('Renews automatically until you cancel'), findsNothing);

      await show([yearly, monthly]);
      expect(find.text('RM50.00/year'), findsOneWidget);
      expect(find.text('Save 17%'), findsOneWidget);
      expect(find.textContaining('Launch offer'), findsNothing);
    });
  }
}
