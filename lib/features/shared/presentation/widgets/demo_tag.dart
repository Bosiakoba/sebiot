import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';
import '../../providers.dart';
import 'theme_access.dart';

/// Visible "Demo data" tag, shown whenever the fake backend is active.
class DemoTag extends ConsumerWidget {
  const DemoTag({super.key, this.label = CommonStrings.demoData});

  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isDemoProvider)) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.xxs,
      ),
      decoration: BoxDecoration(
        border: Border.all(
          color: context.colors.outline,
          width: Sizes.hairline,
        ),
        borderRadius: BorderRadius.circular(Radii.badge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.science_outlined,
            size: Sizes.iconXs,
            color: context.colors.onSurfaceVariant,
          ),
          const SizedBox(width: Space.xs),
          Flexible(
            child: Text(
              label,
              style: context.text.labelSmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
