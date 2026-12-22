import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/config/edition.dart';
import 'package:suno_to_youtube/services/pro_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a phone that saw the tester sheet is a founder for life', () async {
    SharedPreferences.setMockInitialValues({'tester_thanks_seen_v1': true});
    await ProStatus.instance.load();
    expect(ProStatus.instance.isFounder, isTrue);
    expect(ProStatus.instance.isPro, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('founding_tester'), isTrue);
  });

  test('founder code works with any spacing or case, wrong code does not', () async {
    SharedPreferences.setMockInitialValues({});
    await ProStatus.instance.load();
    expect(await ProStatus.instance.redeemFounderCode('nope'), isFalse);
    expect(await ProStatus.instance.redeemFounderCode(' optimist founder 67 '), isTrue);
    expect(ProStatus.instance.isFounder, isTrue);
  });

  test('someone who used the app before launch keeps Pro after updating', () async {
    SharedPreferences.setMockInitialValues({'usage_day': '2026-12-22', 'usage_count': 1});
    await ProStatus.instance.load();
    expect(ProStatus.instance.isFounder, isTrue);
    await ProStatus.instance.load(); // next time they open it
    expect(ProStatus.instance.isFounder, isTrue);
  });

  test('a new user after launch is never made a founder', () async {
    SharedPreferences.setMockInitialValues({});
    await ProStatus.instance.load();
    expect(ProStatus.instance.isFounder, isFalse);
    // They make videos, then open the app again.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('usage_count', 3);
    await prefs.setInt('trial_starter_used', 3);
    await ProStatus.instance.load();
    expect(ProStatus.instance.isFounder, isFalse);
    expect(ProStatus.instance.isPro, isFalse);
  }, skip: kTesterEdition ? 'tester edition: everyone is a founder' : false);

  test('tester edition: a brand new joiner gets Pro for life', () async {
    SharedPreferences.setMockInitialValues({});
    await ProStatus.instance.load();
    expect(ProStatus.instance.isPro, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('founding_tester'), isTrue); // what the paid edition reads
  }, skip: kTesterEdition ? false : 'paid edition');
}
