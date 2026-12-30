import 'package:material_ui/material_ui.dart';

import '../../services/pro_trial.dart';

/// One page of the first-launch tutorial.
class TutorialSlide {
  const TutorialSlide({
    required this.icon,
    required this.title,
    required this.body,
    this.step,
    this.tags = const [],
  });

  final IconData icon;
  final String title;
  final String body;

  /// Which wizard step this slide explains (1 to 4). Null for the welcome.
  final int? step;

  /// Short labels shown as little pills, using the app's own words.
  final List<String> tags;
}

/// The slides, in order. Plain words, and they match the real screens.
final tutorialSlides = <TutorialSlide>[
  const TutorialSlide(
    icon: Icons.music_video_rounded,
    title: 'Welcome to OptiRender',
    body: 'Turn your song and a cover into a music video, right on your phone. '
        'It takes four quick steps.',
    tags: ['No sign up', 'Your files stay on your phone'],
  ),
  const TutorialSlide(
    icon: Icons.audiotrack_rounded,
    step: 1,
    title: 'Pick your song',
    body: 'Choose one track, or switch to Album to join several songs into one video. '
        'If your song has its lyrics inside, like Suno songs do, we read them for you.',
    tags: ['Single', 'Album'],
  ),
  const TutorialSlide(
    icon: Icons.image_rounded,
    step: 2,
    title: 'Pick your cover',
    body: 'Use a picture or a video clip. Then pick the video shape, and what fills '
        'any empty space around your cover.',
    tags: ['16:9', '9:16', '1:1', 'Blur fill'],
  ),
  TutorialSlide(
    icon: Icons.auto_awesome_rounded,
    step: 3,
    title: 'Make it yours',
    body: 'Add lyrics synced by AI, a style, a moving sound wave, a photo slideshow '
        'or a title card. Extras with a PRO tag are part of Pro, and you get '
        '${ProTrial.starterVideos} free Pro videos to try them.',
    tags: const ['Lyrics', 'Styles', 'Sound wave', 'Slideshow'],
  ),
  const TutorialSlide(
    icon: Icons.rocket_launch_rounded,
    step: 4,
    title: 'Make it and share',
    body: 'Tap Make video and your phone builds it. Then slide to publish it on '
        'YouTube, or save it to your Gallery.',
    tags: ['Make video', 'Slide to publish', 'Save to phone'],
  ),
];
