import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

/// A labelled, sideways-scrolling row of options (one is selected).
/// [chipOf] draws each option, so fonts can show in their own typeface
/// and colours as swatches.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.values,
    required this.selected,
    required this.chipOf,
    required this.onSelect,
    this.note,
  });

  final String label;
  final List<T> values;
  final T selected;
  final Widget Function(T value) chipOf;
  final ValueChanged<T> onSelect;

  /// Small hint under the label (e.g. "Turn on Sound wave to see this").
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (note != null) Text(note!, style: const TextStyle(color: Brand.muted, fontSize: 12)),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final v = values[i];
                final on = v == selected;
                return GestureDetector(
                  onTap: () => onSelect(v),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? null : Brand.card,
                      gradient: on ? Brand.gradient : null,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: on ? Colors.transparent : Brand.cardBorder),
                    ),
                    child: chipOf(v),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
