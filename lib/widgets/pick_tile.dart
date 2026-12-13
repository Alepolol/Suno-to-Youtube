import 'package:material_ui/material_ui.dart';

import '../theme/brand.dart';

/// A big tappable box for choosing a file. Shows a gradient border
/// once something has been picked.
class PickTile extends StatelessWidget {
  const PickTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.picked,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool picked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.5), // room for the gradient border
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: picked ? Brand.gradient : null,
        color: picked ? null : Brand.cardBorder,
      ),
      child: Material(
        color: Brand.card,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: picked ? Brand.gradient : null,
                    color: picked ? null : Brand.cardBorder,
                  ),
                  child: Icon(picked ? Icons.check_rounded : icon, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: const TextStyle(color: Brand.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
