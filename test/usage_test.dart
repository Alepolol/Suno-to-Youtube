import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/config/analytics_keys.dart';
import 'package:suno_to_youtube/models/render_job.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/services/usage.dart';

void main() {
  test('with no keys the counter is off and every call is harmless', () async {
    expect(AnalyticsKeys.ready, isFalse);
    await Usage.init(pro: false);
    final job = RenderJob(
      audioPath: 'a.mp3',
      imagePaths: const ['c.jpg'],
      title: 't',
      shape: VideoShape.values.first,
      fit: FitStyle.values.first,
    );
    Usage.step(2);
    Usage.renderStarted(job);
    Usage.renderFinished(job, const Duration(seconds: 90));
    Usage.renderFailed(job);
    Usage.renderCancelled(job, 0.4);
    Usage.dailyLimitHit();
    Usage.shared(vertical: true);
    Usage.paywallOpened();
    Usage.purchaseStarted('P1M');
    Usage.purchaseDone();
    Usage.setPro(true);
  });
}
