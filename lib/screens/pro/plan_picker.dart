import 'package:material_ui/material_ui.dart';

import '../../services/billing_service.dart';
import '../../services/play_problem.dart';
import '../../services/pro_plan.dart';
import '../../services/pro_status.dart';
import '../../theme/brand.dart';
import '../../widgets/gradient_button.dart';
import '../about/privacy_screen.dart';
import 'plan_card.dart';
import 'play_problem_note.dart';

/// The buying part of the upgrade screen: monthly, yearly and lifetime
/// cards with Google Play's prices, a Subscribe (or Buy lifetime) button,
/// and Restore. Subscribers are offered the switch to lifetime.
class PlanPicker extends StatefulWidget {
  const PlanPicker({super.key});

  @override
  State<PlanPicker> createState() => _PlanPickerState();
}

class _PlanPickerState extends State<PlanPicker> {
  final _billing = BillingService.instance;
  int _selected = 1; // yearly by default when there are two plans

  @override
  void initState() {
    super.initState();
    // Try again if Google Play couldn't be reached at app start. After this
    // frame, because it updates the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _billing.init());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_billing, ProStatus.instance]),
      builder: (context, _) {
        final pro = ProStatus.instance;
        final switching = pro.isSubscriberOnly && !pro.previewOn;
        if (pro.isPro && !pro.previewOn && !switching) {
          return _Note(pro.hasLifetime
              ? 'You have lifetime Pro. Thank you for supporting the app! 🙏'
              : 'You have Pro. Thank you for supporting the app! 🙏');
        }
        if (_billing.loading) {
          return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
        }
        if (switching) return _switchToLifetime(_billing.plans.where((p) => p.lifetime).firstOrNull);
        final plans = _billing.plans;
        if (plans.isEmpty) {
          // Google's own reason, so testers and support emails know what's wrong.
          final problem = _billing.loadProblem ?? PlayProblem.noPlans(BillingService.productId);
          return PlayProblemNote(problem: problem, onRetry: _billing.init);
        }
        final sel = _selected.clamp(0, plans.length - 1);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < plans.length; i++)
              PlanCard(
                plan: plans[i],
                selected: i == sel,
                badge: _badgeText(plans, plans[i]),
                onTap: () => setState(() => _selected = i),
              ),
            const SizedBox(height: 16),
            _buyButton(plans[sel]),
            ..._messages(),
            TextButton(onPressed: _billing.restore, child: const Text('Restore purchase')),
            if (plans[sel].hasOffer) ...[
              Text(
                '${plans[sel].isLaunchOffer ? 'Launch offer for new subscribers: ' : ''}'
                '${plans[sel].terms}. Renews automatically until you cancel.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              plans[sel].lifetime
                  ? 'One payment through Google Play. Pro stays on this Google account for good, '
                      'also after a reinstall or on a new phone (tap Restore purchase).'
                  : 'Billed through Google Play. Cancel anytime in Play Store > Payments & subscriptions.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.muted, fontSize: 12),
            ),
            TextButton(onPressed: () => PrivacyScreen.open(context), child: const Text('Privacy policy')),
          ],
        );
      },
    );
  }

  Widget _buyButton(ProPlan plan) => GradientButton(
        label: _billing.buying ? 'Opening Google Play...' : (plan.lifetime ? 'Buy lifetime' : 'Subscribe'),
        icon: plan.lifetime ? Icons.all_inclusive_rounded : Icons.workspace_premium_rounded,
        onPressed: _billing.buying ? null : () => _billing.buy(plan),
      );

  List<Widget> _messages() => [
        if (_billing.error != null) ...[
          const SizedBox(height: 8),
          Text(_billing.error!, textAlign: TextAlign.center, style: const TextStyle(color: Brand.youtubeRed)),
          if (_billing.errorDetail != null) PlayDetailLine(_billing.errorDetail!),
        ],
        if (_billing.note != null) ...[
          const SizedBox(height: 8),
          Text(_billing.note!, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
        ],
      ];

  /// A subscriber already has Pro: thank them, and offer lifetime so they
  /// can stop paying every month. Their subscription doesn't stop by
  /// itself, so the screen says how to cancel it.
  Widget _switchToLifetime(ProPlan? lifetime) {
    const thanks = _Note('You have Pro. Thank you for supporting the app! 🙏');
    if (lifetime == null) return thanks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        thanks,
        const Text('Rather pay once?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        PlanCard(plan: lifetime, selected: true, badge: 'Pay once', onTap: () {}),
        const SizedBox(height: 8),
        _buyButton(lifetime),
        ..._messages(),
        const SizedBox(height: 8),
        const Text(
          'Your subscription keeps renewing until you cancel it. After buying lifetime, cancel it in '
          'Play Store > Payments & subscriptions so you aren\'t charged again.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted, fontSize: 12),
        ),
      ],
    );
  }

  /// "50% off" while a launch offer runs, "Save 17%" on the yearly card,
  /// "Pay once" on lifetime.
  /// Both are worked out from Play's real prices.
  String? _badgeText(List<ProPlan> plans, ProPlan plan) {
    if (plan.lifetime) return 'Pay once';
    if (plan.hasOffer) return '${plan.offerPercent}% off';
    if (!plan.isYearly) return null;
    final monthly = plans.where((p) => !p.isYearly).firstOrNull;
    if (monthly == null) return null;
    final full = monthly.priceMicros * 12;
    if (full <= 0) return null;
    final pct = ((1 - plan.priceMicros / full) * 100).round();
    return pct > 0 ? 'Save $pct%' : null;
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
