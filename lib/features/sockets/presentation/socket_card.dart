import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/socket_visual.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/sockets_controller.dart';

/// One socket: tactile 3D socket visual, badge, name (tap to rename), status
/// line and switch. The switch always shows the confirmed state, never the
/// requested one.
class SocketCard extends StatelessWidget {
  const SocketCard({
    super.key,
    required this.row,
    required this.live,
    required this.onToggle,
    required this.onRename,
    required this.onDismiss,
    this.onOpen,
  });

  final SocketRow row;
  final bool live;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRename;
  final VoidCallback onDismiss;
  final VoidCallback? onOpen;

  /// The status chip for the row: kind, words and icon.
  static (StatusKind, String, IconData?) statusOf(SocketRow row) {
    final s = row.socket;
    if (row.isPending) {
      return (
        StatusKind.pending,
        row.pendingTarget ?? s.confirmed != SwitchState.on
            ? SocketStrings.switchingOn
            : SocketStrings.switchingOff,
        null,
      );
    }
    final at = s.lastConfirmedUtc;
    return switch (s.confirmed) {
      SwitchState.on => (
        StatusKind.confirmed,
        at == null
            ? SocketStrings.onNoTime
            : SocketStrings.onConfirmed(AppTime.time(at)),
        Icons.power_settings_new_rounded,
      ),
      SwitchState.off => (
        StatusKind.offline,
        at == null
            ? SocketStrings.offNoTime
            : SocketStrings.offConfirmed(AppTime.time(at)),
        Icons.power_off_outlined,
      ),
      SwitchState.unknown => (
        StatusKind.offline,
        SocketStrings.stateUnknown,
        Icons.help_outline_rounded,
      ),
    };
  }

  /// Spoken state, for example "Socket 2, Kettle, on, confirmed".
  static String semanticsOf(SocketRow row, {required bool live}) {
    final s = row.socket;
    final state = switch (s.confirmed) {
      SwitchState.on => CommonStrings.on.toLowerCase(),
      SwitchState.off => CommonStrings.off.toLowerCase(),
      SwitchState.unknown => CommonStrings.unknown.toLowerCase(),
    };
    final sync = switch (row.sync) {
      SyncPending() => CommonStrings.pending.toLowerCase(),
      SyncFailed() => CommonStrings.failed.toLowerCase(),
      _ when !live => CommonStrings.offline.toLowerCase(),
      _ => CommonStrings.confirmed.toLowerCase(),
    };
    return SocketStrings.semantics(s.number.value, s.name, state, sync);
  }

  @override
  Widget build(BuildContext context) {
    final s = row.socket;
    final (kind, label, icon) = statusOf(row);
    final failed = row.sync is SyncFailed
        ? (row.sync as SyncFailed).failure
        : row.nameSync is SyncFailed
        ? (row.nameSync as SyncFailed).failure
        : null;
    final flash = row.sync is SyncConfirmed && !context.reduceMotion;
    final canSwitch = live && !row.isPending;
    final on = s.confirmed == SwitchState.on;
    final accent = row.isPending
        ? context.status.pending
        : context.tactile.glowActive;
    return InstrumentCard(
      highlighted: on || row.isPending,
      glowColor: accent,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              TactileSocketVisual(
                state: s.confirmed,
                pending: row.isPending,
                size: Sizes.socketMini,
                badge: CommonStrings.socketBadge(s.number.value),
              ),
              const SizedBox(width: Space.smd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      button: true,
                      label: SocketStrings.renameSemantics(s.name),
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Radii.badge),
                        onTap: live && row.nameSync is! SyncPending
                            ? onRename
                            : null,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: Sizes.touch - Space.md,
                          ),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  s.name,
                                  style: context.text.titleMedium,
                                ),
                              ),
                              const SizedBox(width: Space.xs),
                              Icon(
                                Icons.edit_outlined,
                                size: Sizes.iconXs,
                                color: context.colors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    StatusChip(
                      kind: kind,
                      label: label,
                      icon: icon,
                      emphasised: flash,
                    ),
                    if (row.nameSync is SyncPending) ...[
                      const SizedBox(height: Space.xs),
                      const StatusChip(
                        kind: StatusKind.pending,
                        label: SocketStrings.renaming,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.xs),
              Semantics(
                label: semanticsOf(row, live: live),
                toggled: on,
                enabled: canSwitch,
                excludeSemantics: true,
                child: Switch(
                  value: on,
                  onChanged: canSwitch ? onToggle : null,
                ),
              ),
            ],
          ),
          if (failed != null) ...[
            const SizedBox(height: Space.smd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: Sizes.iconSm,
                  color: context.status.fault,
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    FailureMessages.of(failed),
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onDismiss,
                child: const Text(CommonStrings.dismiss),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
