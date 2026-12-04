import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../domain/entities/schedule.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/socket_visual.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/timers_controller.dart';
import 'countdown_remaining_label.dart';
import 'set_timer_sheet.dart';

class CountdownTab extends ConsumerWidget {
  const CountdownTab({super.key, required this.countdowns, required this.live});

  final List<Countdown> countdowns;
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sockets = ref.watch(boardSessionProvider).sockets;
    final sync = ref.watch(commandSyncProvider);
    return ListView(
      padding: const EdgeInsets.all(Space.md),
      children: [
        for (var i = 0; i < sockets.length; i++) ...[
          FadeSlideIn(
            order: i,
            child: _CountdownRow(
              socket: sockets[i],
              countdown: countdowns
                  .where((c) => c.socket == sockets[i].number)
                  .firstOrNull,
              sync:
                  sync[SyncKeys.countdown(sockets[i].number)] ??
                  const SyncIdle(),
              live: live,
            ),
          ),
          const SizedBox(height: Space.smd),
        ],
      ],
    );
  }
}

class _CountdownRow extends ConsumerWidget {
  const _CountdownRow({
    required this.socket,
    required this.countdown,
    required this.sync,
    required this.live,
  });

  final SocketUnit socket;
  final Countdown? countdown;
  final ItemSync sync;
  final bool live;

  Future<void> _set(BuildContext context, WidgetRef ref) async {
    final choice = await showSetTimerSheet(
      context,
      socketName: socket.name,
      currentState: socket.confirmed,
    );
    if (choice == null) return;
    await ref
        .read(timersProvider.notifier)
        .setCountdown(socket.number, target: choice.$1, after: choice.$2);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = sync is SyncPending;
    final enabled = live && !pending;
    final c = countdown;
    return InstrumentCard(
      highlighted: c != null || pending,
      glowColor: pending ? context.status.pending : context.tactile.glowActive,
      onTap: () => context.push(Routes.socketDetail(socket.number.value)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              TactileSocketVisual(
                state: socket.confirmed,
                pending: pending,
                size: Sizes.socketMini,
                badge: CommonStrings.socketBadge(socket.number.value),
              ),
              const SizedBox(width: Space.smd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(socket.name, style: context.text.titleSmall),
                    const SizedBox(height: Space.xs),
                    if (pending)
                      const StatusChip(
                        kind: StatusKind.pending,
                        label: CommonStrings.pending,
                      )
                    else if (c == null)
                      Text(TimerStrings.noTimer, style: context.text.bodySmall)
                    else
                      CountdownRemainingLabel(countdown: c),
                    if (sync case SyncFailed(:final failure)) ...[
                      const SizedBox(height: Space.xs),
                      Text(
                        FailureMessages.of(failure),
                        style: context.text.bodySmall?.copyWith(
                          color: context.status.fault,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Align(
            alignment: Alignment.centerRight,
            child: c == null
                ? OutlinedButton.icon(
                    onPressed: enabled ? () => _set(context, ref) : null,
                    icon: const Icon(Icons.timer_outlined, size: Sizes.iconSm),
                    label: const Text(TimerStrings.setTimer),
                  )
                : TextButton(
                    onPressed: enabled
                        ? () => ref
                              .read(timersProvider.notifier)
                              .cancelCountdown(socket.number)
                        : null,
                    child: const Text(TimerStrings.cancel),
                  ),
          ),
        ],
      ),
    );
  }
}
