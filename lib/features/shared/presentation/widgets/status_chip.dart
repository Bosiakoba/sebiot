import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import 'theme_access.dart';

/// The four status kinds. Each pairs a colour with an icon and a word.
enum StatusKind { confirmed, pending, fault, offline }

/// A pill with an icon, a word and a status colour. Never colour alone.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.kind,
    required this.label,
    this.icon,
    this.emphasised = false,
  });

  final StatusKind kind;
  final String label;

  /// Overrides the kind's default icon (Pending always shows a spinner).
  final IconData? icon;

  /// Fills the pill more strongly (used for the confirmed flash).
  final bool emphasised;

  static IconData defaultIcon(StatusKind k) => switch (k) {
    StatusKind.confirmed => Icons.check_circle_outline_rounded,
    StatusKind.pending => Icons.schedule_rounded,
    StatusKind.fault => Icons.error_outline_rounded,
    StatusKind.offline => Icons.cloud_off_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final s = context.status;
    final color = switch (kind) {
      StatusKind.confirmed => s.confirmed,
      StatusKind.pending => s.pending,
      StatusKind.fault => s.fault,
      StatusKind.offline => s.offline,
    };
    return AnimatedContainer(
      duration: context.reduceMotion ? Duration.zero : Motion.settle,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm + Space.xxs,
        vertical: Space.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: emphasised ? Emphasis.subtle * 2 : Emphasis.subtle,
        ),
        borderRadius: BorderRadius.circular(Radii.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (kind == StatusKind.pending && icon == null)
            SizedBox.square(
              dimension: Sizes.spinner,
              child: CircularProgressIndicator(
                strokeWidth: Sizes.spinnerStroke,
                color: color,
                semanticsLabel: label,
              ),
            )
          else
            Icon(icon ?? defaultIcon(kind), size: Sizes.iconXs, color: color),
          const SizedBox(width: Space.xs + Space.xxs),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
