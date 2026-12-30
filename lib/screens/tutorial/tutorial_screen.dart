import 'package:material_ui/material_ui.dart';

import '../../services/tutorial_seen.dart';
import '../../theme/brand.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/tutorial/page_dots.dart';
import '../../widgets/tutorial/slide_view.dart';
import 'tutorial_slides.dart';

/// The swipe-through tutorial. Shows once on first launch, and again any
/// time from About > How it works. Skip, swipe, or tap Next.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  /// Text on the button of the last slide.
  static const doneLabel = 'Make my first video';

  /// Opens the tutorial. Finishes when it is closed.
  static Future<void> open(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const TutorialScreen()),
      );

  /// First launch only: shows the tutorial if this phone hasn't seen it.
  /// It is marked as seen first, so it never shows twice, even if the
  /// app is closed half way through.
  static Future<void> maybeShow(BuildContext context) async {
    if (await TutorialSeen.isSeen()) return;
    await TutorialSeen.markSeen();
    if (!context.mounted) return;
    await open(context);
  }

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _pages = PageController();
  int _page = 0;

  int get _last => tutorialSlides.length - 1;
  int get _steps => tutorialSlides.where((s) => s.step != null).length;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  void _next() {
    if (_page >= _last) return _close();
    _pages.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final onLast = _page == _last;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Brand.backgroundGlow),
        child: SafeArea(
          child: Column(
            children: [
              // Skip, top right. Hidden on the last slide (the big button closes it).
              SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: onLast
                      ? null
                      : TextButton(
                          onPressed: _close,
                          child: const Text('Skip', style: TextStyle(color: Brand.muted, fontSize: 15)),
                        ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: tutorialSlides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => SlideView(slide: tutorialSlides[i], totalSteps: _steps),
                ),
              ),
              const SizedBox(height: 16),
              PageDots(count: tutorialSlides.length, current: _page),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: GradientButton(
                    label: onLast ? TutorialScreen.doneLabel : 'Next',
                    icon: onLast ? Icons.movie_creation_rounded : null,
                    onPressed: _next,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
