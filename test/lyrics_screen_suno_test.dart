import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/screens/lyrics/lyrics_screen.dart';
import 'package:suno_to_youtube/services/lyrics/embedded_lyrics.dart';
import 'package:suno_to_youtube/utils/srt.dart';

void main() {
  testWidgets('Suno lyrics fill in, and instant timing is offered until edited', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    final text = File('test/fixtures/suno_lyrics.txt').readAsStringSync();
    final timed = linesFromSrt(parseSrt(File('test/fixtures/suno_subs.srt').readAsStringSync()), songSeconds: 192);
    LyricsResult? got;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => got = await LyricsScreen.open(c,
              audioPath: '/song.m4a', text: '', synced: const [], embedded: EmbeddedLyrics(text: text, timed: timed)),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Found the lyrics inside your song'), findsOneWidget);
    expect(find.text('53 lines will show on screen'), findsOneWidget);
    expect(find.text("Use the song's own timing · instant"), findsOneWidget);

    // Editing the lyrics: Suno's timing no longer fits.
    await tester.enterText(find.byType(TextField), '$text\nOne extra line');
    await tester.pump();
    expect(find.text("Use the song's own timing · instant"), findsNothing);
    expect(find.text('Auto-sync with AI'), findsOneWidget);

    // Put it back and use Suno's timing.
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.text("Use the song's own timing · instant"));
    await tester.pumpAndSettle();
    expect(got?.lines.length, 53);
    expect(got?.syncing, isFalse);
  });
}
