import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/play_problem.dart';
import '../../theme/brand.dart';

/// Shown on the Pro screen instead of the plans when Google Play didn't
/// send them: plain words, Google's own reason in small text (tap to copy),
/// and a Try again button.
class PlayProblemNote extends StatelessWidget {
  const PlayProblemNote({super.key, required this.problem, required this.onRetry});
  final PlayProblem problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Text(problem.plain, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
          if (problem.detail != null) PlayDetailLine(problem.detail!),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

/// Google's exact words, small. Tapping copies them, to paste in an email.
class PlayDetailLine extends StatelessWidget {
  const PlayDetailLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: text));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied. Paste it in your email to us.')));
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 11)),
      ),
    );
  }
}
