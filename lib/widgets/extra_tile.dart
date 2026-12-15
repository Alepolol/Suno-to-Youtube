import 'package:material_ui/material_ui.dart';

import '../theme/brand.dart';
import 'pro_badge.dart';

/// One Pro feature row on the Extras step: icon, title, subtitle, and
/// whatever control goes on the right (a switch, a button...).
/// When [locked], the control is replaced by a lock and the whole row
/// opens the upgrade screen instead.
class ExtraTile extends StatelessWidget {
  const ExtraTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.locked,
    required this.onTap,
    this.trailing,
    this.child,
    this.pro = true,
  });

  /// Shows the PRO tag. False for the free extras (sound wave, title card).
  final bool pro;

  final IconData icon;
  final String title;
  final String subtitle;
  final bool locked;
  final VoidCallback onTap;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Brand.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, color: Brand.sunoOrange),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (pro) ...[const SizedBox(width: 8), const ProBadge()],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(subtitle, style: const TextStyle(color: Brand.muted, fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (locked)
                      const Icon(Icons.lock_rounded, color: Brand.muted)
                    else
                      ?trailing,
                  ],
                ),
                if (!locked && child != null) ...[const SizedBox(height: 12), child!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
