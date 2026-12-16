import 'package:material_ui/material_ui.dart';

import '../../services/pro_status.dart';
import '../../theme/brand.dart';

/// On the Pro screen: founders see a thank-you card; everyone else gets a
/// small "Have a founder code?" link (for testers on a new phone).
class FounderSection extends StatelessWidget {
  const FounderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProStatus.instance,
      builder: (context, _) {
        if (ProStatus.instance.isFounder) return const _FounderCard();
        return TextButton(
          onPressed: () => _askForCode(context),
          child: const Text('Have a founder code?'),
        );
      },
    );
  }

  Future<void> _askForCode(BuildContext context) async {
    final field = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Founder code'),
        content: TextField(
          controller: field,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'Type your code'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, field.text), child: const Text('Unlock')),
        ],
      ),
    );
    field.dispose();
    if (code == null || !context.mounted) return;
    final ok = await ProStatus.instance.redeemFounderCode(code);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Welcome back, founder! Pro is yours for life 🎁' : 'That code didn\'t work. Check it and try again.'),
    ));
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
