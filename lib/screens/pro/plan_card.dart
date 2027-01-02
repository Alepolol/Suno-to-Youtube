import 'package:material_ui/material_ui.dart';

import '../../services/pro_plan.dart';
import '../../theme/brand.dart';

/// One plan on the upgrade screen: its name, a badge like "Save 17%", and
/// the price on its own line, so long prices (e.g. rupiah) always fit.
/// With a launch offer, the renewal price sits right below it. The lifetime
/// card says plainly that it's paid once and never renews.
class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.plan, required this.selected, required this.onTap, this.badge});
  final ProPlan plan;
  final bool selected;
  final VoidCallback onTap;

  /// Small coloured label, e.g. "Save 17%" or "50% off".
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: selected ? Brand.gradient : null,
        color: selected ? null : Brand.cardBorder,
      ),
      child: Material(
        color: Brand.card,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    color: selected ? Brand.sunoOrange : Brand.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      if (plan.isLaunchOffer)
                        const Text('Launch offer, limited time',
                            style: TextStyle(color: Brand.sunoOrange, fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(plan.firstLine, style: const TextStyle(fontWeight: FontWeight.w600)),
                      if (plan.thenLine != null) Text(plan.thenLine!),
                      if (plan.lifetime)
                        const Text('Pro forever. No subscription, nothing renews.',
                            style: TextStyle(color: Brand.muted, fontSize: 13)),
                    ],
                  ),
                ),
                if (badge != null) ...[const SizedBox(width: 10), _Badge(badge!)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(gradient: Brand.gradient, borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }
}
