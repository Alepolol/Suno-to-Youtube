import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/config/edition.dart';
import 'package:suno_to_youtube/screens/pro/plan_picker.dart';
import 'package:suno_to_youtube/services/billing_service.dart';
import 'package:suno_to_youtube/services/pro_plan.dart';
import 'package:suno_to_youtube/services/pro_status.dart';
import 'package:suno_to_youtube/theme/brand.dart';

PricingPhaseWrapper step(num rm, String period) => PricingPhaseWrapper(
      billingCycleCount: 0,
      billingPeriod: period,
      formattedPrice: 'RM${rm.toStringAsFixed(2)}',
      priceAmountMicros: (rm * 1000000).round(),
      priceCurrencyCode: 'MYR',
      recurrenceMode: RecurrenceMode.infiniteRecurring,
    );

SubscriptionOfferDetailsWrapper entry(String plan, PricingPhaseWrapper s) => SubscriptionOfferDetailsWrapper(
      basePlanId: plan,
      offerTags: const [],
      offerIdToken: '$plan/base',
      pricingPhases: [s],
    );

List<GooglePlayProductDetails> subs() => GooglePlayProductDetails.fromProductDetails(ProductDetailsWrapper(
      description: '',
      name: 'OptiRender Pro',
      productId: BillingService.productId,
      productType: ProductType.subs,
      title: 'OptiRender Pro',
      subscriptionOfferDetails: [entry('yearly', step(50, 'P1Y')), entry('monthly', step(5, 'P1M'))],
    ));

List<GooglePlayProductDetails> lifetime() => GooglePlayProductDetails.fromProductDetails(ProductDetailsWrapper(
      description: '',
      name: 'OptiRender Pro Lifetime',
      productId: BillingService.lifetimeId,
      productType: ProductType.inapp,
      title: 'OptiRender Pro Lifetime',
      oneTimePurchaseOfferDetails: OneTimePurchaseOfferDetailsWrapper(
        formattedPrice: 'RM99.90',
        priceAmountMicros: 99900000,
        priceCurrencyCode: 'MYR',
      ),
    ));

PurchaseDetails bought(String id, [PurchaseStatus s = PurchaseStatus.purchased]) => PurchaseDetails(
      purchaseID: '', productID: id, status: s, transactionDate: null,
      verificationData: PurchaseVerificationData(localVerificationData: '', serverVerificationData: '', source: 'test'),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final b = BillingService.instance;

  test('lifetime shows last, as a one-time price', () {
    final p = plansFromPlay([...lifetime(), ...subs()]);
    expect(p.map((e) => e.label), ['Monthly', 'Yearly', 'Lifetime']);
    final l = p.last;
    expect(l.lifetime, isTrue);
    expect(l.isYearly, isFalse);
    expect(l.terms, 'RM99.90 once');
    expect(l.thenLine, isNull);
    expect(l.details.offerToken, isNull);
  });

  test('without a lifetime product in Play, only the two plans show', () {
    expect(plansFromPlay(subs()).map((e) => e.label), ['Monthly', 'Yearly']);
  });

  group('owning lifetime', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'launch_check_v1': true});
      await ProStatus.instance.load();
    });

    test('buying lifetime unlocks Pro and is remembered', () async {
      b.buying = true;
      await b.onPurchases([bought(BillingService.lifetimeId)]);
      expect(b.buying, isFalse);
      expect(ProStatus.instance.isPro, isTrue);
      expect(ProStatus.instance.hasLifetime, isTrue);
      await ProStatus.instance.load(); // next app start
      expect(ProStatus.instance.isPro, isTrue);
    });

    test('a subscription ending never turns lifetime Pro off', () async {
      await b.applyOwnership(true, lifetime: true);
      await b.applyOwnership(false, lifetime: true);
      expect(ProStatus.instance.isPro, isTrue);
      await b.applyOwnership(null, lifetime: null); // offline
      expect(ProStatus.instance.isPro, isTrue);
    });

    test('lifetime goes off only when Play clearly says it is gone (refund)', () async {
      await b.applyOwnership(false, lifetime: true);
      await b.applyOwnership(false, lifetime: false);
      expect(ProStatus.instance.isPro, isFalse);
    });

    test('a pending lifetime payment does not unlock Pro', () async {
      await b.onPurchases([bought(BillingService.lifetimeId, PurchaseStatus.pending)]);
      expect(ProStatus.instance.isPro, isFalse);
    });

    test('subscriber only is offered the switch, lifetime owners are not', () async {
      await b.applyOwnership(true, lifetime: false);
      expect(ProStatus.instance.isSubscriberOnly, !kTesterEdition);
      await b.applyOwnership(true, lifetime: true);
      expect(ProStatus.instance.isSubscriberOnly, isFalse);
    });
  });

  for (final width in [320.0, 411.0]) {
    testWidgets('upgrade screen shows lifetime at ${width}px', (t) async {
      if (kTesterEdition) return;
      SharedPreferences.setMockInitialValues({'launch_check_v1': true});
      await ProStatus.instance.load();
      t.view.physicalSize = Size(width * 2, 2400);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      b
        ..available = true
        ..loading = false
        ..error = null
        ..note = null
        ..buying = false
        ..plans = plansFromPlay([...subs(), ...lifetime()]);
      Future<void> show() => t.pumpWidget(MaterialApp(
            theme: Brand.theme(),
            home: Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(20), child: PlanPicker(key: UniqueKey())))),
          ));
      await show();
      expect(find.text('Lifetime'), findsOneWidget);
      expect(find.text('RM99.90 once'), findsOneWidget);
      expect(find.text('Pay once'), findsOneWidget);
      expect(find.text('Subscribe'), findsOneWidget);
      await t.tap(find.text('Lifetime'));
      await t.pump();
      expect(find.text('Buy lifetime'), findsOneWidget);
      expect(find.text('Subscribe'), findsNothing);
      expect(find.textContaining('One payment through Google Play'), findsOneWidget);
      expect(t.takeException(), isNull);

      // A subscriber sees thanks plus the switch to lifetime.
      await ProStatus.instance.setPaid(true);
      await show();
      expect(find.textContaining('You have Pro'), findsOneWidget);
      expect(find.text('Rather pay once?'), findsOneWidget);
      expect(find.text('Buy lifetime'), findsOneWidget);
      expect(find.textContaining('cancel it in Play Store'), findsOneWidget);

      // A lifetime owner just gets thanks.
      await ProStatus.instance.setLifetime(true);
      await show();
      expect(find.textContaining('You have lifetime Pro'), findsOneWidget);
      expect(find.text('Buy lifetime'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
