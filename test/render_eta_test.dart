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

  test('guesses from the very start, then switches to the main stage', () {
    var now = DateTime(2026);
    final eta = RenderEta(clock: () => now);
    eta.start();
    expect(eta.label(0.0), isNull); // nothing to go on yet
    now = now.add(const Duration(seconds: 5)); // 5s for 5% => 95s left
    expect(eta.secondsLeft(0.05), closeTo(95, 0.01));
    eta.startStage(0.1);
    now = now.add(
      const Duration(seconds: 10),
    ); // main: 10s for 10% => 80s at 20%
    // Smoothed toward the main-stage guess, not stuck on the rough one.
    expect(eta.secondsLeft(0.2), closeTo(95 * 0.7 + 80 * 0.3, 0.01));
  });

  test('album join resets the rough guess when the bar restarts', () {
    var now = DateTime(2026);
    final eta = RenderEta(clock: () => now);
    eta.start();
    now = now.add(const Duration(seconds: 30));
    eta.secondsLeft(0.03); // join done
    eta.secondsLeft(0.0); // bar starts again
    now = now.add(const Duration(seconds: 4)); // 4s for 4% => 96s
    expect(
      eta.secondsLeft(0.04),
      closeTo(96 * 0.3 + (30 / 0.03 * 0.97) * 0.7, 0.5),
    );
  });

  test('sound wave and title card are free', () {
    const job = RenderJob(
        audioPath: 'a.mp3', imagePaths: ['c.png'], title: 't', shape: VideoShape.original, fit: FitStyle.blur,
        waveform: true, titleCard: true);
    expect(job.usesPro, isFalse);
  });
}
