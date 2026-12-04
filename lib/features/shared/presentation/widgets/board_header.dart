import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../domain/services/board_status_resolver.dart';
import '../../application/board_session_controller.dart';
import 'demo_tag.dart';
import 'motion_primitives.dart';
import 'status_chip.dart';
import 'theme_access.dart';

/// The link status chip: Live, Last known or Offline.
class LinkChip extends StatelessWidget {
  const LinkChip({super.key, required this.link});
  final LinkState link;

  @override
  Widget build(BuildContext context) => switch (link) {
    LinkState.live => const StatusChip(
      kind: StatusKind.confirmed,
      label: CommonStrings.live,
      icon: Icons.sensors_rounded,
    ),
    LinkState.stale => const StatusChip(
      kind: StatusKind.pending,
      label: CommonStrings.lastKnownChip,
      icon: Icons.history_rounded,
    ),
    LinkState.offline || LinkState.notPaired => const StatusChip(
      kind: StatusKind.offline,
      label: CommonStrings.offline,
    ),
  };
}

/// Pinned page header: title, board name, link chip, demo tag, and quick
/// settings orb. Sits above scrollable content with a crisp hairline bottom.
class BoardHeader extends ConsumerWidget {
  const BoardHeader({
    super.key,
    required this.title,
    this.showBoardName = true,
    this.showSettingsAction = true,
  });

  final String title;
  final bool showBoardName;
  final bool showSettingsAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(boardSessionProvider);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(
          bottom: BorderSide(
            color: context.colors.outlineVariant.withValues(
              alpha: Emphasis.rim,
            ),
            width: Sizes.hairline,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.md,
          Space.smd,
          Space.md,
          Space.smd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: context.text.headlineMedium),
                  ),
                ),
                if (showSettingsAction) ...[
                  const SizedBox(width: Space.sm),
                  TactileOrbButton(
                    icon: Icons.settings_outlined,
                    tooltip: CommonStrings.openSettings,
                    onTap: () => context.push(Routes.settings),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (showBoardName && s.board != null)
                  Text(
                    s.board!.name,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                LinkChip(link: s.status.link),
                const DemoTag(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
