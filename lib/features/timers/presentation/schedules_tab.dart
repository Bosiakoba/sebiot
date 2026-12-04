import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/schedule.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/confirm_dialog.dart';
import '../../shared/presentation/widgets/empty_view.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/section_header.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/timers_controller.dart';
import 'schedule_form.dart';

Future<void> openScheduleForm(
  BuildContext context, {
  Schedule? initial,
  SocketNumber? initialSocket,
}) => showTactileSheet<void>(
  context: context,
  builder: (_) => ScheduleForm(initial: initial, initialSocket: initialSocket),
);

class SchedulesTab extends ConsumerWidget {
  const SchedulesTab({super.key, required this.schedules, required this.live});

  final List<Schedule> schedules;
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (schedules.isEmpty) {
      return const EmptyView(
        icon: Icons.event_repeat_outlined,
        title: TimerStrings.emptyTitle,
        body: TimerStrings.emptyBody,
      );
    }
    final sockets = ref.watch(boardSessionProvider).sockets;
    var order = 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.md,
        0,
        Space.md,
        Space.xxl + Space.xl,
      ),
      children: [
        for (final s in sockets)
          if (schedules.any((x) => x.socket == s.number)) ...[
            SectionHeader(s.name),
            FadeSlideIn(
              order: order++,
              child: InstrumentCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (i, sch)
                        in schedules
                            .where((x) => x.socket == s.number)
                            .indexed) ...[
                      if (i > 0) const Divider(),
                      _ScheduleRow(
                        schedule: sch,
                        socketName: s.name,
                        live: live,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
      ],
    );
  }
}

class _ScheduleRow extends ConsumerWidget {
  const _ScheduleRow({
    required this.schedule,
    required this.socketName,
    required this.live,
  });

  final Schedule schedule;
  final String socketName;
  final bool live;

  Future<void> _openActions(BuildContext context, WidgetRef ref) async {
    final ctl = ref.read(timersProvider.notifier);
    final action = await showTactileSheet<String>(
      context: context,
      builder: (c) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TactileSheetHeader(
            icon: Icons.event_repeat_rounded,
            title: TimerStrings.scheduleActionsTitle,
            subtitle: socketName,
          ),
          const SizedBox(height: Space.md),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.edit_outlined, color: c.colors.primary),
            title: const Text(TimerStrings.edit),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(c).pop(TimerStrings.edit),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.delete_outline_rounded, color: c.status.fault),
            title: Text(
              TimerStrings.delete,
              style: TextStyle(color: c.status.fault),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(c).pop(TimerStrings.delete),
          ),
        ],
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == TimerStrings.edit) {
      await openScheduleForm(context, initial: schedule);
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: TimerStrings.deleteTitle,
      body: TimerStrings.deleteBody,
      confirmLabel: TimerStrings.delete,
      destructive: true,
    );
    if (ok) await ctl.remove(schedule);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync =
        ref.watch(commandSyncProvider)[SyncKeys.schedule(schedule.id)] ??
        const SyncIdle();
    final pending = sync is SyncPending;
    final ctl = ref.read(timersProvider.notifier);
    final window = TimerStrings.window(
      AppTime.hourMinute(schedule.onAt.hour, schedule.onAt.minute),
      AppTime.hourMinute(schedule.offAt.hour, schedule.offAt.minute),
    );
    final days = schedule.days.length == 7
        ? TimerStrings.everyDay
        : [
            for (final d in Weekday.values)
              if (schedule.days.contains(d)) TimerStrings.weekdays[d.index],
          ].join(', ');
    final saved = schedule.confirmed && !pending;
    return InkWell(
      onTap: live && !pending ? () => _openActions(context, ref) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.sm, Space.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    schedule.isOvernight
                        ? '$window${TimerStrings.nextDay}'
                        : window,
                    style: context.readings.readingSmall,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(days, style: context.text.bodySmall),
                  const SizedBox(height: Space.sm),
                  StatusChip(
                    kind: saved ? StatusKind.confirmed : StatusKind.pending,
                    label: saved
                        ? TimerStrings.savedOnBoard
                        : TimerStrings.waitingForBoard,
                    icon: saved ? Icons.memory_rounded : null,
                  ),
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
            Switch(
              value: schedule.enabled,
              onChanged: live && !pending
                  ? (v) => ctl.setEnabled(schedule, v)
                  : null,
            ),
            IconButton(
              tooltip: TimerStrings.moreFor(socketName),
              onPressed: live && !pending
                  ? () => _openActions(context, ref)
                  : null,
              icon: const Icon(Icons.more_horiz_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
