import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/app_links.dart';
import '../../theme/brand.dart';
import '../pro/founder_code_dialog.dart';
import '../tutorial/tutorial_screen.dart';
import 'privacy_screen.dart';

/// The i button at the top of every step: privacy, licences and contact.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _email = 'alif@optimistcreative.studio';

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));

  Future<void> _copyEmail(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: _email));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email address copied.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Brand.black, title: const Text('About')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const GradientText('OptiRender', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('By Optimist Creative Studio', style: TextStyle(color: Brand.muted, fontSize: 15)),
            const SizedBox(height: 20),
            _Row(
              icon: Icons.slideshow_rounded,
              title: 'How it works',
              subtitle: 'See the quick tutorial again',
              onTap: () => TutorialScreen.open(context),
            ),
            _Row(
              icon: Icons.shield_outlined,
              title: 'Privacy policy',
              subtitle: 'Your files stay on your phone',
              onTap: () => PrivacyScreen.open(context),
            ),
            _Row(
              icon: Icons.mail_outline_rounded,
              title: 'Get help',
              subtitle: '$_email · tap to copy',
              onTap: () => _copyEmail(context),
              // Hidden way in for founding testers on a new phone.
              onLongPress: () => askForFounderCode(context),
            ),
            _Row(
              icon: Icons.star_outline_rounded,
              title: 'Rate OptiRender',
              subtitle: 'A quick review helps other musicians find it',
              onTap: () => AppLinks.rate(),
            ),
            _Row(
              icon: Icons.share_outlined,
              title: 'Share OptiRender',
              subtitle: 'Send the app to a friend who makes music',
              onTap: () => AppLinks.share(),
            ),
            _Row(
              icon: Icons.code_rounded,
              title: 'Open source licences',
              subtitle: 'FFmpeg and the other free software inside',
              onTap: () => showLicensePage(context: context, applicationName: 'OptiRender'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.subtitle, required this.onTap, this.onLongPress});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 4),
        leading: Icon(icon, color: Brand.sunoOrange),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(color: Brand.muted)),
        trailing: const Icon(Icons.chevron_right_rounded, color: Brand.muted),
        onTap: onTap,
        onLongPress: onLongPress,
      );
}
