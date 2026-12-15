import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suno_to_youtube/models/frame_options.dart';
import 'package:suno_to_youtube/screens/steps/publish_step.dart';

void main() {
  testWidgets('ready video offers Watch and Save to phone', (tester) async {
    var watched = 0, saved = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PublishStep(
          title: 'Ilham',
          imagePath: null,
          shape: VideoShape.original,
          fit: FitStyle.blur,
          rendering: false,
          progress: 1,
          videoReady: true,
          onRender: () {},
          onCancel: () {},
          onPublish: () async {},
          onPreview: () => watched++,
          onSave: () => saved++,
          onStartOver: () {},
          onSameLook: () {},
          remaining: null,
        ),
      ),
    ));
    await tester.tap(find.text('Watch'));
    await tester.tap(find.text('Save to phone'));
    expect(watched, 1);
    expect(saved, 1);
  });
}
