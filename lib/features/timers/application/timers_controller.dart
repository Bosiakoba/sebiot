import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../../domain/entities/command.dart';
import '../../../domain/entities/schedule.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../../domain/services/schedule_validator.dart';
import '../../../domain/usecases/list_schedules.dart';
import '../../../domain/value_objects/command_id.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/providers.dart';

/// Schedules and countdowns. Nothing counts as saved until the board
/// confirms it; after each acknowledgement the list is reloaded from the
/// board's record.
class TimersController extends AsyncNotifier<TimersSnapshot> {
  static const validator = ScheduleValidator();

  @override
  Future<TimersSnapshot> build() async {
    // A countdown ends when the board reports the socket switched.
    ref.listen(boardSessionProvider.select((s) => s.sockets), (_, _) {
      if (state.value?.countdowns.isNotEmpty ?? false) refresh();
    });
    return _load();
  }

  Future<TimersSnapshot> _load() async {
    final r = await ref.read(listSchedulesProvider).call();
    return switch (r) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  Future<void> refresh() async {
    final r = await ref.read(listSchedulesProvider).call();
    if (!ref.mounted) return;
    if (r case Ok(:final value)) state = AsyncData(value);
  }

  Future<Result<Acknowledged>?> _run(
    String key,
    Future<Result<Acknowledged>> Function(CommandId id) send,
  ) => ref
      .read(commandSyncProvider.notifier)
      .run(key, send, onConfirmed: (_) => refresh(), onTimeout: refresh);

  Future<Result<Acknowledged>?> setCountdown(
    SocketNumber n, {
    required SwitchState target,
    required Duration after,
  }) => _run(
    SyncKeys.countdown(n),
    (id) => ref
        .read(setCountdownProvider)
        .call(n, target: target, after: after, id: id),
  );

  Future<Result<Acknowledged>?> cancelCountdown(SocketNumber n) => _run(
    SyncKeys.countdown(n),
    (id) => ref.read(cancelCountdownProvider).call(n, id: id),
  );

  /// The first problem with [s], or null.
  ScheduleIssue? check(Schedule s) =>
      validator.check(s, state.value?.schedules ?? const []);

  Future<Result<Acknowledged>?> saveSchedule(
    Schedule s, {
    required bool isNew,
  }) => _run(
    isNew ? SyncKeys.newSchedule : SyncKeys.schedule(s.id),
    (id) => ref
        .read(saveScheduleProvider)
        .call(s, existing: state.value?.schedules ?? const [], id: id),
  );

  Future<Result<Acknowledged>?> setEnabled(Schedule s, bool enabled) =>
      saveSchedule(s.copyWith(enabled: enabled), isNew: false);

  Future<Result<Acknowledged>?> remove(Schedule s) => _run(
    SyncKeys.schedule(s.id),
    (id) => ref.read(removeScheduleProvider).call(s.id, id: id),
  );

  /// A new id for a schedule the owner is creating.
  String newScheduleId() => ref.read(idGeneratorProvider).next();
}

final timersProvider = AsyncNotifierProvider<TimersController, TimersSnapshot>(
  TimersController.new,
);
