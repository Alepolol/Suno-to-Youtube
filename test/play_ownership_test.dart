import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/services/billing_service.dart';
import 'package:suno_to_youtube/services/play_ownership.dart';
import 'package:suno_to_youtube/services/pro_status.dart';

PurchaseDetails owned(String id, PurchaseStatus s) => PurchaseDetails(
  purchaseID: '', productID: id, status: s, transactionDate: null,
  verificationData: PurchaseVerificationData(localVerificationData: '', serverVerificationData: '', source: 'test'),
);

bool? answer(List<PurchaseDetails> list, {bool failed = false}) => ownsProduct(
  owned: list,
  error: failed ? IAPError(source: 'google_play', code: 'restore_transactions_failed', message: 'BillingResponse.networkError') : null,
  productId: BillingService.productId,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const id = BillingService.productId;

  test('Play\'s answer: owns, does not own, or no clear answer', () {
    expect(answer([owned(id, PurchaseStatus.purchased)]), isTrue);
    expect(answer([]), isFalse);
    expect(answer([owned('other', PurchaseStatus.purchased)]), isFalse);
    expect(answer([owned(id, PurchaseStatus.pending)]), isFalse);
    expect(answer([owned(id, PurchaseStatus.purchased)], failed: true), isNull);
  });

  test('a paying user keeps Pro when Play gives no clear answer', () async {
    SharedPreferences.setMockInitialValues({'pro_cached': true, 'launch_check_v1': true});
    await ProStatus.instance.load();
    expect(ProStatus.instance.isFounder, isFalse); // a real paying user, not a tester
    expect(ProStatus.instance.isPro, isTrue);
    await BillingService.instance.applyOwnership(null); // slow or offline
    expect(ProStatus.instance.isPro, isTrue);
    // Still Pro next time the app opens.
    await ProStatus.instance.load();
    expect(ProStatus.instance.isPro, isTrue);
  });

  test('Pro turns off only when Play clearly says no', () async {
    SharedPreferences.setMockInitialValues({'pro_cached': true, 'launch_check_v1': true});
    await ProStatus.instance.load();
    await BillingService.instance.applyOwnership(false);
    expect(ProStatus.instance.isPro, isFalse);
    await BillingService.instance.applyOwnership(true);
    expect(ProStatus.instance.isPro, isTrue);
  });
}
