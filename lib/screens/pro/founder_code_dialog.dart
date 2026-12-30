import 'package:material_ui/material_ui.dart';

import '../../services/pro_status.dart';

/// Asks a founding tester for the founder code and unlocks Pro if it's right.
///
/// Not shown on the Pro screen any more (every free user saw it there, and
/// one leaked code would give anyone Pro for life). Testers on a new phone
/// email for help and are told the hidden way in: long-press "Get help" in
/// About.
Future<void> askForFounderCode(BuildContext context) async {
  final code = await showDialog<String>(context: context, builder: (_) => const _FounderCodeDialog());
  if (code == null || !context.mounted) return;
  final ok = await ProStatus.instance.redeemFounderCode(code);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(ok ? 'Welcome back, founder! Pro is yours for life 🎁' : 'That code didn\'t work. Check it and try again.'),
  ));
}

/// Owns its text box, so the box is cleaned up only after the dialog has
/// fully closed (the old version cleaned it up mid-animation).
class _FounderCodeDialog extends StatefulWidget {
  const _FounderCodeDialog();

  @override
  State<_FounderCodeDialog> createState() => _FounderCodeDialogState();
}

class _FounderCodeDialogState extends State<_FounderCodeDialog> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Founder code'),
      content: TextField(
        controller: _field,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(hintText: 'Type your code'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, _field.text), child: const Text('Unlock')),
      ],
    );
  }
}
