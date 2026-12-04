import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import 'theme_access.dart';

/// The app's 3-dot hardware mark: four socket dots in a sculpted obsidian
/// rounded square with three warm electric-gold lit dots and one resting dot.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = Sizes.touch + Space.md});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tactile = context.tactile;
    final dotSize = size * 0.22;
    final pad = size * 0.22;
    Widget dot(bool on) => Container(
      width: dotSize,
      height: dotSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? c.primary : c.surfaceContainerHigh,
        border: on
            ? null
            : Border.all(color: c.outlineVariant, width: Sizes.hairline),
        boxShadow: [
          if (on)
            BoxShadow(
              color: tactile.glowActive.withValues(alpha: Emphasis.glowStrong),
              blurRadius: dotSize * 0.85,
            ),
        ],
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: c.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(
            color: c.primary.withValues(alpha: Emphasis.disabled),
            width: Sizes.hairline * 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: tactile.glowActive.withValues(alpha: Emphasis.glowSoft),
              blurRadius: size * 0.45,
            ),
          ],
        ),
        padding: EdgeInsets.all(pad),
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
