import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import 'theme_access.dart';

/// The app's mark: four socket dots in a hairline tactile square, drawn from
/// theme colours with a warm glow on active sockets (no third-party artwork).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  static const _size = Sizes.touch + Space.md;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tactile = context.tactile;
    Widget dot(bool on) => Container(
      width: Sizes.statusDot + Space.xs,
      height: Sizes.statusDot + Space.xs,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? c.primary : c.outlineVariant,
        boxShadow: [
          if (on)
            BoxShadow(
              color: tactile.glowActive.withValues(alpha: Emphasis.glowStrong),
              blurRadius: Space.sm,
            ),
        ],
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: c.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(
            color: c.primary.withValues(alpha: Emphasis.disabled),
            width: Sizes.hairline,
          ),
          boxShadow: [
            BoxShadow(
              color: tactile.glowActive.withValues(alpha: Emphasis.faint * 2),
              blurRadius: Space.lg,
            ),
          ],
        ),
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [dot(true), dot(true)],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [dot(false), dot(true)],
            ),
          ],
        ),
      ),
    );
  }
}
