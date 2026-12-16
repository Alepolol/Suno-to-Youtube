import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
}
