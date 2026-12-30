import 'package:material_ui/material_ui.dart';

import '../../services/pro_status.dart';
import '../../theme/brand.dart';

/// On the Pro screen: founders see a thank-you card. Everyone else sees
/// nothing here (the founder code is entered from About, see
/// founder_code_dialog.dart).
class FounderSection extends StatelessWidget {
  const FounderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProStatus.instance,
      builder: (context, _) =>
          ProStatus.instance.isFounder ? const _FounderCard() : const SizedBox.shrink(),
    );
  }
}

class _FounderCard extends StatelessWidget {
  const _FounderCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: Brand.gradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Text('🎁', style: TextStyle(fontSize: 30)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Founding tester', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                SizedBox(height: 2),
                Text('You helped build this app, so Pro is yours free, for life. Thank you.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
