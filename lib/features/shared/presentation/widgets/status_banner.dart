import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import 'theme_access.dart';

/// Banner severity.
enum BannerKind { info, warning, fault }

/// Full-width banner under the app bar, with an icon and optional action.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.kind,
    required this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final BannerKind kind;
  final String message;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      BannerKind.info => context.colors.primary,
      BannerKind.warning => context.status.pending,
      BannerKind.fault => context.status.fault,
    };
    final defaultIcon = switch (kind) {
      BannerKind.info => Icons.info_outline_rounded,
      BannerKind.warning => Icons.cloud_off_rounded,
      BannerKind.fault => Icons.power_off_rounded,
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.smd,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: Emphasis.subtle),
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? defaultIcon, size: Sizes.iconMd, color: color),
            const SizedBox(width: Space.smd),
            Expanded(
              child: Text(
                message,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: Space.sm),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
