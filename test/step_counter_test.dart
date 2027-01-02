import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/services/billing_service.dart';
import 'package:suno_to_youtube/services/step_counter.dart';

PurchaseDetails pro(PurchaseStatus s) => PurchaseDetails(
      purchaseID: 'GPA.secret', productID: BillingService.productId, status: s, transactionDate: null,
      verificationData: PurchaseVerificationData(localVerificationData: '', serverVerificationData: '', source: 'test'),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = StepCounter.instance;
  late List<String> sent;
  List<String> steps() => [for (final b in sent) (jsonDecode(b) as Map)['event'] as String];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sent = [];
    c
      ..reset()
      ..sender = (b) async => sent.add(b);
  });
  tearDown(() => c.sender = null);

  test('sends the step and "android", nothing else', () async {
    c.count(CountedStep.renderDone);
    await pumpEventQueue();
    expect(jsonDecode(sent.single), {'source': 'android', 'event': 'render_done'});
  });

  test('first open counts only on a phone with nothing saved', () async {
    await c.appOpened();
    await pumpEventQueue();
    expect(steps(), ['first_open', 'open']);

    sent.clear();
    c.reset();
    SharedPreferences.setMockInitialValues({'launch_check_v1': true});
    await c.appOpened();
    await pumpEventQueue();
    expect(steps(), ['open']);
  });

  test('countOnce counts once, count counts every time', () async {
    c
      ..countOnce(CountedStep.cover)
      ..countOnce(CountedStep.cover)
      ..count(CountedStep.renderStart)
      ..count(CountedStep.renderStart);
    await pumpEventQueue();
    expect(steps(), ['cover', 'render_start', 'render_start']);
  });

  test('no internet never causes an error', () async {
    c.sender = (_) async => throw Exception('offline');
    c.count(CountedStep.open);
    c.sender = (_) => throw Exception('straight away');
    c.count(CountedStep.open);
    await pumpEventQueue();
  });

  test('a new purchase counts, a restored or cancelled one does not', () async {
    await BillingService.instance.onPurchases([pro(PurchaseStatus.restored), pro(PurchaseStatus.canceled)]);
    await pumpEventQueue();
    expect(steps(), isEmpty);
    await BillingService.instance.onPurchases([pro(PurchaseStatus.purchased)]);
    await pumpEventQueue();
    expect(steps(), ['purchase']);
    expect(sent.single, isNot(contains('GPA')));
  });
}
