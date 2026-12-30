import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/screens/pro/play_problem_note.dart';
import 'package:suno_to_youtube/services/billing_service.dart';
import 'package:suno_to_youtube/services/play_problem.dart';
import 'package:suno_to_youtube/theme/brand.dart';

IAPError playError(String code, [String? why]) =>
    IAPError(source: 'google_play', code: 'purchase_error', message: 'BillingResponse.$code', details: why);

void main() {
  test('Google\'s code is kept word for word as the detail', () {
    final p = PlayProblem.fromError(playError('developerError', 'Invalid offer token'));
    expect(p.detail, contains('BillingResponse.developerError'));
    expect(p.detail, contains('Invalid offer token'));
    expect(p.plain, contains('our side'));
  });

  test('each common Play problem gets its own plain words', () {
    expect(PlayProblem.fromError(playError('networkError')).plain, contains('internet'));
    expect(PlayProblem.fromError(playError('serviceUnavailable')).plain, contains('internet'));
    expect(PlayProblem.fromError(playError('billingUnavailable')).plain, contains('Play Store'));
    expect(PlayProblem.fromError(playError('itemAlreadyOwned')).plain, contains('Restore purchase'));
    expect(PlayProblem.fromError(playError('itemUnavailable')).plain, contains('country'));
    expect(PlayProblem.fromError('something odd').plain, contains('try again'));
  });

  test('no plans and no error says the product was not found', () {
    final res = ProductDetailsResponse(productDetails: const [], notFoundIDs: const ['suno_pro']);
    final p = BillingService.plansProblem(res, const [])!;
    expect(p.detail, contains('suno_pro'));
    expect(p.detail, contains('not found'));
  });

  test('no plans because of an error shows Google\'s error', () {
    final res = ProductDetailsResponse(
      productDetails: const [],
      notFoundIDs: const ['suno_pro'],
      error: playError('serviceDisconnected'),
    );
    expect(BillingService.plansProblem(res, const [])!.detail, contains('serviceDisconnected'));
  });

  testWidgets('Pro screen problem note shows Google\'s reason and Try again works', (t) async {
    var tries = 0;
    await t.pumpWidget(MaterialApp(
      theme: Brand.theme(),
      home: Scaffold(
        body: PlayProblemNote(problem: PlayProblem.noPlans('suno_pro'), onRetry: () => tries++),
      ),
    ));
    expect(find.textContaining('installed OptiRender from Google Play'), findsOneWidget);
    expect(find.textContaining('Google Play said:'), findsOneWidget);
    await t.tap(find.text('Try again'));
    expect(tries, 1);
  });
}
