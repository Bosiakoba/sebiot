import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import 'theme_access.dart';

/// Smooth staggered entrance animation (fade + upward settle). Respects
/// reduced-motion settings by rendering immediately with zero delay.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.order = 0,
  });

  final Widget child;
  final int order;

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return child;
    final totalMs =
        Motion.entrance.inMilliseconds +
        (order * Motion.staggerStep.inMilliseconds);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * Motion.slideOffset),
          child: c,
        ),
      ),
      child: child,
    );
  }
}

/// Smoothly interpolates a numeric reading (for example whole-board watts)
/// so live telemetry ticks glide instead of snapping.
class AnimatedReadingNumber extends StatelessWidget {
  const AnimatedReadingNumber({
    super.key,
    required this.value,
    required this.formatter,
    required this.style,
  });

  final double value;
  final String Function(double) formatter;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) {
      return Text(formatter(value), style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: Motion.counter,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => Text(formatter(animated), style: style),
    );
  }
}

/// Tactile circular action orb with a recessed dark center and optional
/// warm accent glow when active.
class TactileOrbButton extends StatelessWidget {
  const TactileOrbButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
    this.large = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool active;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final tactile = context.tactile;
    final c = context.colors;
    final dim = large ? Sizes.orbButtonLarge : Sizes.orbButton;
    final duration = context.reduceMotion ? Duration.zero : Motion.quick;
    final enabled = onTap != null;
    final iconColor = !enabled
        ? c.onSurfaceVariant.withValues(alpha: Emphasis.disabled)
        : active
        ? c.primary
        : c.onSurface;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: c.surface.withValues(alpha: 0),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: dim,
              height: dim,
              padding: const EdgeInsets.all(Space.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tactile.orbOuter,
                border: Border.all(
                  color: active
                      ? c.primary.withValues(alpha: Emphasis.rim)
                      : c.outlineVariant,
                  width: Sizes.hairline,
                ),
                boxShadow: [
                  if (active)
                    BoxShadow(
                      color: tactile.glowActive.withValues(
                        alpha: Emphasis.glowSoft,
                      ),
                      blurRadius: Space.md,
                      spreadRadius: Sizes.hairline,
                    ),
                ],
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tactile.orbInner,
                ),
                child: Icon(
                  icon,
                  size: large ? Sizes.iconLg : Sizes.iconMd,
                  color: iconColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
