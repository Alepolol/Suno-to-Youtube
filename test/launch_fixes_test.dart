import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/models/render_job.dart';
import 'package:suno_to_youtube/models/style/video_style.dart';
import 'package:suno_to_youtube/services/billing_service.dart';
import 'package:suno_to_youtube/services/pro_status.dart';

PurchaseDetails answer(String id, PurchaseStatus s) => PurchaseDetails(
  purchaseID: '', productID: id, status: s, transactionDate: null,
  verificationData: PurchaseVerificationData(localVerificationData: '', serverVerificationData: '', source: 'test'),
);

RenderJob job({bool wave = false, VideoStyle style = const VideoStyle()}) => RenderJob(
  audioPath: 'a.mp3', imagePaths: const ['a.png'], title: 't',
  shape: VideoShape.original, fit: FitStyle.values.first, waveform: wave, style: style,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final b = BillingService.instance;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProStatus.instance.load();
    await ProStatus.instance.setPaid(false);
    b.buying = true;
  });

  // Google Play sends these with an empty product ID.
  for (final s in [PurchaseStatus.canceled, PurchaseStatus.error]) {
    test('Subscribe works again after ${s.name}', () async {
      await b.onPurchases([answer('', s)]);
      expect(b.buying, isFalse);
      expect(ProStatus.instance.isPro, isFalse);
    });
  }

  test('pending frees the button but does not unlock Pro', () async {
    await b.onPurchases([answer(BillingService.productId, PurchaseStatus.pending)]);
    expect(b.buying, isFalse);
    expect(b.note, isNotNull);
    expect(ProStatus.instance.isPro, isFalse);
  });

  test('only a real suno_pro purchase unlocks Pro', () async {
    await b.onPurchases([answer('', PurchaseStatus.purchased)]);
    expect(ProStatus.instance.isPro, isFalse);
    await b.onPurchases([answer(BillingService.productId, PurchaseStatus.purchased)]);
    expect(ProStatus.instance.isPro, isTrue);
  });

  test('a styled sound wave counts as Pro, a plain one stays free', () {
    const styled = VideoStyle(themeId: 'ember');
    expect(job(wave: true).usesPro, isFalse);
    expect(job(style: const VideoStyle(lyricY: 0.4)).usesPro, isFalse);
    expect(job(wave: true, style: const VideoStyle(lyricY: 0.4)).usesPro || styled == const VideoStyle(), isTrue);
  });
}
