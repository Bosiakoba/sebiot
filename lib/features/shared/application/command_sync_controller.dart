import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../../domain/entities/command.dart';
import '../../../domain/value_objects/command_id.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../providers.dart';
import 'board_session_controller.dart';

/// How long Confirmed is shown before returning to Idle.
const kConfirmedHold = Duration(milliseconds: 1500);

/// The sync state of one changeable item (master prompt 10.1).
sealed class ItemSync {
  const ItemSync();
}

final class SyncIdle extends ItemSync {
  const SyncIdle();
}

final class SyncPending extends ItemSync {
  const SyncPending(this.id, this.sentAtUtc);
  final CommandId id;
  final DateTime sentAtUtc;
}

/// Shown briefly, then Idle.
final class SyncConfirmed extends ItemSync {
  const SyncConfirmed(this.atUtc);
  final DateTime atUtc;
}

/// Shown until dismissed or retried.
final class SyncFailed extends ItemSync {
  const SyncFailed(this.failure);
  final Failure failure;
}

/// Keys for [CommandSyncController].
abstract final class SyncKeys {
  static String socket(SocketNumber n) => 'socket:${n.value}';
  static String socketName(SocketNumber n) => 'socketName:${n.value}';
  static String schedule(String id) => 'schedule:$id';
  static String countdown(SocketNumber n) => 'countdown:${n.value}';
  static const tariff = 'tariff';
  static const policy = 'policy';
  static const newSchedule = 'schedule:new';
}

/// Enforces the command lifecycle: no optimistic update, one send per
/// action, no automatic retry, and nothing sent unless the link is live.
class CommandSyncController extends Notifier<Map<String, ItemSync>> {
  final Map<String, Timer> _timers = {};

  @override
  Map<String, ItemSync> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
    });
    return const {};
  }

  ItemSync of(String key) => state[key] ?? const SyncIdle();

  void _set(String key, ItemSync s) {
    _timers.remove(key)?.cancel();
    state = {...state, key: s};
  }

  /// Runs one command for [key]. Returns null if the item is already
  /// Pending, and Err(BoardOfflineFailure) without sending anything when
  /// the link is not live (the item stays Idle).
  Future<Result<Acknowledged>?> run(
    String key,
    Future<Result<Acknowledged>> Function(CommandId id) send, {
    void Function(Acknowledged ack)? onConfirmed,
    Future<void> Function()? onTimeout,
  }) async {
    if (of(key) is SyncPending) return null;
    if (!ref.read(linkLiveProvider)) {
      return const Err(BoardOfflineFailure('link not live'));
    }
    final id = CommandId(ref.read(idGeneratorProvider).next());
    _set(key, SyncPending(id, ref.read(clockProvider).nowUtc()));
    final result = await send(id);
    if (!ref.mounted) return result;
    final current = of(key);
    if (current is! SyncPending || current.id != id) return result;
    switch (result) {
      case Ok(:final value):
        onConfirmed?.call(value);
        final confirmed = SyncConfirmed(value.confirmedAtUtc);
        _set(key, confirmed);
        _timers[key] = Timer(kConfirmedHold, () {
          _timers.remove(key);
          if (identical(state[key], confirmed)) _set(key, const SyncIdle());
        });
      case Err(failure: ValidationFailure()):
        _set(key, const SyncIdle()); // nothing was sent
      case Err(failure: final TimeoutFailure f):
        _set(key, SyncFailed(f));
        // Show what the board reports rather than guess.
        await onTimeout?.call();
      case Err(:final failure):
        _set(key, SyncFailed(failure));
    }
    return result;
  }

  /// Clears a failure.
  void dismiss(String key) {
    if (of(key) is SyncFailed) _set(key, const SyncIdle());
  }
}

final commandSyncProvider =
    NotifierProvider<CommandSyncController, Map<String, ItemSync>>(
      CommandSyncController.new,
    );
