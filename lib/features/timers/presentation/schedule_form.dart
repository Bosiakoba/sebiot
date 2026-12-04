import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/schedule.dart';
import '../../../domain/services/schedule_validator.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/timers_controller.dart';

/// Words for each schedule issue.
String scheduleIssueText(ScheduleIssue i) => switch (i) {
  ScheduleIssue.noDays => TimerStrings.noDays,
  ScheduleIssue.sameTimes => TimerStrings.sameTimes,
  ScheduleIssue.tooMany => TimerStrings.tooMany,
};

/// Create or edit a schedule inside a tactile bottom sheet. Closes only
/// after the board confirms.
class ScheduleForm extends ConsumerStatefulWidget {
  const ScheduleForm({super.key, this.initial, this.initialSocket});
  final Schedule? initial;
  final SocketNumber? initialSocket;

  @override
  ConsumerState<ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends ConsumerState<ScheduleForm> {
  late SocketNumber _socket =
      widget.initial?.socket ?? widget.initialSocket ?? SocketNumber.one;
  late Set<Weekday> _days = {...?widget.initial?.days};
  late TimeOfDayValue _on = widget.initial?.onAt ?? const TimeOfDayValue(18, 0);
  late TimeOfDayValue _off =
      widget.initial?.offAt ?? const TimeOfDayValue(22, 0);
  late bool _enabled = widget.initial?.enabled ?? true;
  String? _error;

  bool get _isNew => widget.initial == null;

  Future<void> _pick(bool on) async {
    final current = on ? _on : _off;
    final t = await showTactileTimePickerSheet(
      context,
      title: on ? TimerStrings.turnOnAt : TimerStrings.turnOffAt,
      initial: current,
    );
    if (t == null) return;
    setState(() {
      on ? _on = t : _off = t;
    });
  }

  Future<void> _save() async {
    final ctl = ref.read(timersProvider.notifier);
    final draft = Schedule(
      id: widget.initial?.id ?? ctl.newScheduleId(),
      socket: _socket,
      days: _days,
      onAt: _on,
      offAt: _off,
      enabled: _enabled,
      confirmed: false,
    );
    final issue = ctl.check(draft);
    if (issue != null) {
      setState(() => _error = scheduleIssueText(issue));
      return;
    }
    setState(() => _error = null);
    final r = await ctl.saveSchedule(draft, isNew: _isNew);
    if (!mounted || r == null) return;
    r.when(
      ok: (_) => Navigator.of(context).pop(),
      err: (f) => setState(() => _error = FailureMessages.of(f)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sockets = ref.watch(boardSessionProvider).sockets;
    final key = _isNew
        ? SyncKeys.newSchedule
        : SyncKeys.schedule(widget.initial!.id);
    final pending = ref.watch(commandSyncProvider)[key] is SyncPending;
    final live = ref.watch(linkLiveProvider);
    Widget timeField(String label, TimeOfDayValue v, bool on) => Expanded(
      child: OutlinedButton(
        onPressed: pending ? null : () => _pick(on),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(Space.md),
          alignment: Alignment.centerLeft,
          backgroundColor: context.colors.surfaceContainer,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.readings.label),
            const SizedBox(height: Space.xs),
            Text(
              AppTime.hourMinute(v.hour, v.minute),
              style: context.readings.readingSmall,
            ),
          ],
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TactileSheetHeader(
          icon: Icons.event_repeat_rounded,
          title: _isNew ? TimerStrings.addSchedule : TimerStrings.editSchedule,
        ),
        const SizedBox(height: Space.lg),
        DropdownButtonFormField<SocketNumber>(
          initialValue: _socket,
          decoration: const InputDecoration(
            labelText: TimerStrings.socket,
            prefixIcon: Icon(Icons.power_outlined),
          ),
          items: [
            for (final s in sockets)
              DropdownMenuItem(value: s.number, child: Text(s.name)),
          ],
          onChanged: pending
              ? null
              : (v) => setState(() => _socket = v ?? _socket),
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            Expanded(
              child: Text(TimerStrings.days, style: context.text.titleSmall),
            ),
            TextButton(
              onPressed: pending
                  ? null
                  : () => setState(() => _days = {...Weekday.values}),
              child: const Text(TimerStrings.everyDay),
            ),
          ],
        ),
        Wrap(
          spacing: Space.xs,
          runSpacing: Space.xs,
          children: [
            for (final d in Weekday.values)
              FilterChip(
                label: Text(TimerStrings.weekdays[d.index]),
                selected: _days.contains(d),
                onSelected: pending
                    ? null
                    : (v) => setState(
                        () => v ? _days.add(d) : _days.remove(d),
                      ),
              ),
          ],
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            timeField(TimerStrings.turnOnAt, _on, true),
            const SizedBox(width: Space.smd),
            timeField(TimerStrings.turnOffAt, _off, false),
          ],
        ),
        const SizedBox(height: Space.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(TimerStrings.enabled),
          value: _enabled,
          onChanged: pending ? null : (v) => setState(() => _enabled = v),
        ),
        if (_error != null) ...[
          Text(
            _error!,
            style: context.text.bodyMedium?.copyWith(
              color: context.status.fault,
            ),
          ),
          const SizedBox(height: Space.sm),
        ],
        if (!live) ...[
          Text(TimerStrings.offlineMessage, style: context.text.bodySmall),
          const SizedBox(height: Space.sm),
        ],
        const SizedBox(height: Space.sm),
        if (pending)
          const Center(
            child: StatusChip(
              kind: StatusKind.pending,
              label: TimerStrings.waitingForBoard,
            ),
          )
        else
          FilledButton(
            onPressed: live ? _save : null,
            child: const Text(TimerStrings.saveSchedule),
          ),
      ],
    );
  }
}
