import 'package:flutter_test/flutter_test.dart';
import 'package:suno_to_youtube/models/render_job.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/utils/render_eta.dart';

void main() {
  test('guesses time left from the main stage speed', () {
    var now = DateTime(2026);
    final eta = RenderEta(clock: () => now);
    eta.startStage(0.1);
    expect(eta.label(0.12), isNull); // too early
    now = now.add(const Duration(seconds: 10)); // 10s for 10% => 80s left at 20%
    expect(eta.secondsLeft(0.2), closeTo(80, 0.01));
    expect(formatLeft(80), 'About 1 min left');
    expect(formatLeft(35), 'About 40s left');
    expect(formatLeft(5), 'Almost done');
    expect(formatLeft(200), 'About 3 min left');
  });

  test('sound wave and title card are free', () {
    const job = RenderJob(
        audioPath: 'a.mp3', imagePaths: ['c.png'], title: 't', shape: VideoShape.original, fit: FitStyle.blur,
        waveform: true, titleCard: true);
    expect(job.usesPro, isFalse);
  });
}
