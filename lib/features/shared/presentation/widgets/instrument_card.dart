import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import 'theme_access.dart';

/// A hairline tactile card with optional active accent glow and subtle
/// press-scale micro-interaction when interactive.
class InstrumentCard extends StatefulWidget {
  const InstrumentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.md),
    this.onTap,
    this.glowColor,
    this.highlighted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? glowColor;
  final bool highlighted;

  @override
  State<InstrumentCard> createState() => _InstrumentCardState();
}

class _InstrumentCardState extends State<InstrumentCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;
    final pressDuration = context.reduceMotion ? Duration.zero : Motion.quick;
    final accent = widget.glowColor;
    final borderColor = widget.highlighted && accent != null
        ? accent.withValues(alpha: Emphasis.rim)
        : colors.outlineVariant;

    Widget card = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: borderColor, width: Sizes.hairline),
        boxShadow: [
          if (widget.highlighted && accent != null)
            BoxShadow(
              color: accent.withValues(alpha: Emphasis.faint * 2.2),
              blurRadius: Sizes.glowBlur,
              spreadRadius: Sizes.hairline,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card),
        child: Material(
          color: colors.surfaceContainerLowest.withValues(alpha: 0),
          child: widget.onTap == null
              ? Padding(padding: widget.padding, child: widget.child)
              : InkWell(
                  onTap: widget.onTap,
                  onHighlightChanged: (v) {
                    if (mounted && _pressed != v) {
                      setState(() => _pressed = v);
                    }
                  },
                  child: Padding(padding: widget.padding, child: widget.child),
                ),
        ),
      ),
    );

    if (widget.onTap != null && !context.reduceMotion) {
      card = AnimatedScale(
        scale: _pressed ? Motion.pressScale : 1.0,
        duration: pressDuration,
        curve: Curves.easeOutCubic,
        child: card,
      );
    }

    return card;
  }
}
