import 'package:material_ui/material_ui.dart';

import '../../config/privacy_policy.dart';
import '../../theme/brand.dart';

/// The full privacy policy, readable without internet.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Brand.black, title: const Text('Privacy policy')),
      body: SafeArea(
        child: SelectionArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              const Text('Last updated $privacyUpdated', style: TextStyle(color: Brand.muted, fontSize: 13)),
              const SizedBox(height: 14),
              const Text(privacySummary, style: TextStyle(fontSize: 17, height: 1.5, fontWeight: FontWeight.w600)),
              for (final (heading, text) in privacySections) ...[
                const SizedBox(height: 26),
                Text(heading, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(text, style: const TextStyle(fontSize: 15, height: 1.55, color: Color(0xFFD0D0D0))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
