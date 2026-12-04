import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import 'theme_access.dart';

/// Label above, value in the reading style, unit beside it. Reads as one
/// semantic node.
class ReadingTile extends StatelessWidget {
  const ReadingTile({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.semanticsLabel,
    this.unitFirst = false,
    this.footer,
  });

  final String label;
  final String value;
  final String unit;

  /// Spoken form, for example "Power, 1,240 watts".
  final String semanticsLabel;

  /// Money puts the currency before the value.
  final bool unitFirst;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final r = context.readings;
    final unitText = Text(unit, style: r.readingSmallUnit);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: r.label),
          const SizedBox(height: Space.xs),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: Space.xs,
            children: [
              if (unitFirst) unitText,
              Text(value, style: r.readingSmall),
              if (!unitFirst) unitText,
            ],
          ),
          if (footer != null) ...[const SizedBox(height: Space.xs), footer!],
        ],
      ),
    );
  }
}
