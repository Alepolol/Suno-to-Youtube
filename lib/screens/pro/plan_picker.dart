import 'package:material_ui/material_ui.dart';

import '../../services/billing_service.dart';
import '../../services/pro_status.dart';
import '../../theme/brand.dart';
import '../../widgets/gradient_button.dart';

/// The buying part of the upgrade screen: monthly/yearly cards with
/// Google Play's prices, a Subscribe button, and Restore.
class PlanPicker extends StatefulWidget {
  const PlanPicker({super.key});

  @override
  State<PlanPicker> createState() => _PlanPickerState();
}

class _PlanPickerState extends State<PlanPicker> {
  final _billing = BillingService.instance;
  int _selected = 1; // yearly by default when there are two plans

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_billing, ProStatus.instance]),
      builder: (context, _) {
        if (ProStatus.instance.isPro && !ProStatus.instance.previewOn) {
          return const _Note('You have Pro. Thank you for supporting the app! 🙏');
        }
        if (!_billing.available) {
          return const _Note('Google Play isn\'t available on this device right now.');
        }
        if (_billing.loading) {
          return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
        }
        final plans = _billing.plans;
        if (plans.isEmpty) {
          return const _Note('Pro plans aren\'t available yet. Check back soon.');
        }
        final sel = _selected.clamp(0, plans.length - 1);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < plans.length; i++)
              _PlanCard(
                plan: plans[i],
                selected: i == sel,
                saving: _savingText(plans, plans[i]),
                onTap: () => setState(() => _selected = i),
              ),
            const SizedBox(height: 16),
            GradientButton(
              label: _billing.buying ? 'Opening Google Play...' : 'Subscribe',
              icon: Icons.workspace_premium_rounded,
              onPressed: _billing.buying ? null : () => _billing.buy(plans[sel]),
            ),
            if (_billing.error != null) ...[
              const SizedBox(height: 8),
              Text(_billing.error!, textAlign: TextAlign.center, style: const TextStyle(color: Brand.youtubeRed)),
            ],
            TextButton(onPressed: _billing.refresh, child: const Text('Restore purchase')),
            const Text(
              'Billed through Google Play. Cancel anytime in Play Store > Payments & subscriptions.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.muted, fontSize: 12),
            ),
          ],
        );
      },
    );
  }

  /// "Save 33%" on the yearly card, worked out from Play's real prices.
  String? _savingText(List<ProPlan> plans, ProPlan plan) {
    if (!plan.isYearly) return null;
    final monthly = plans.where((p) => !p.isYearly).firstOrNull;
    if (monthly == null) return null;
    final full = monthly.details.rawPrice * 12;
    if (full <= 0) return null;
    final pct = ((1 - plan.details.rawPrice / full) * 100).round();
    return pct > 0 ? 'Save $pct%' : null;
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.selected, required this.onTap, this.saving});
  final ProPlan plan;
  final bool selected;
  final VoidCallback onTap;
  final String? saving;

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
                Expanded(child: Text(plan.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                if (saving != null)
                  Container(
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(gradient: Brand.gradient, borderRadius: BorderRadius.circular(8)),
                    child: Text(saving!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                Text('${plan.price} ${plan.perText}', style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
    );
  }
}
