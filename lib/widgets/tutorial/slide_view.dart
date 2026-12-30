import 'package:material_ui/material_ui.dart';

import '../../screens/tutorial/tutorial_slides.dart';
import '../../theme/brand.dart';

/// Draws one tutorial slide: a glowing icon, the step, title, text and pills.
/// Scrolls on short phones or with big text, so nothing gets cut off.
class SlideView extends StatelessWidget {
  const SlideView({super.key, required this.slide, required this.totalSteps});

  final TutorialSlide slide;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Art(icon: slide.icon),
              const SizedBox(height: 32),
              if (slide.step != null) ...[
                Text(
                  'STEP ${slide.step} OF $totalSteps',
                  style: const TextStyle(
                    color: Brand.muted,
                    fontSize: 12,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              GradientText(
                slide.title,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                slide.body,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, height: 1.45),
              ),
              if (slide.tags.isNotEmpty) ...[
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final t in slide.tags) _Tag(t)],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Big round badge with the slide's icon painted in the brand gradient.
class _Art extends StatelessWidget {
  const _Art({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 148,
      height: 148,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Brand.card,
        border: Border.all(color: Brand.cardBorder),
        boxShadow: const [BoxShadow(color: Color(0x44FF4A00), blurRadius: 48, spreadRadius: 4)],
      ),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (b) => Brand.gradient.createShader(b),
        child: Icon(icon, size: 68, color: Colors.white),
      ),
    );
  }
}

/// Small rounded label, like the chips on the real screens.
class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Brand.cardBorder),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13, color: Brand.muted, fontWeight: FontWeight.w600)),
    );
  }
}
