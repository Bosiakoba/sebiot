import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../../domain/usecases/rename_socket.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/providers.dart';

/// One socket row: the confirmed record plus its sync states.
final class SocketRow {
  const SocketRow({
    required this.socket,
    required this.sync,
    required this.nameSync,
    required this.pendingTarget,
  });

  final SocketUnit socket;
  final ItemSync sync;
  final ItemSync nameSync;

  /// The requested state while Pending; never shown as the switch position.
  final bool? pendingTarget;

  bool get isPending => sync is SyncPending;
}

/// The Socket control screen state.
final class SocketsView {
  const SocketsView({required this.rows, required this.live});
  final List<SocketRow> rows;
  final bool live;
}

class SocketsController extends Notifier<Map<int, bool>> {
  /// Requested targets by socket number, held only while Pending.
  @override
  Map<int, bool> build() => const {};

  /// Switches a socket. Returns a failure only when nothing was sent
  /// (offline), so the screen can say why.
  Future<Failure?> toggle(SocketNumber n, {required bool on}) async {
    state = {...state, n.value: on};
    final session = ref.read(boardSessionProvider.notifier);
    final r = await ref
        .read(commandSyncProvider.notifier)
        .run(
          SyncKeys.socket(n),
          (id) => ref.read(switchSocketProvider).call(n, on: on, id: id),
          onConfirmed: (ack) => session.confirmSocket(
            n,
            confirmed: on ? SwitchState.on : SwitchState.off,
            atUtc: ack.confirmedAtUtc,
          ),
          onTimeout: session.refresh,
        );
    if (ref.mounted) state = {...state}..remove(n.value);
    final f = r?.failureOrNull;
    return f is BoardOfflineFailure &&
            ref.read(commandSyncProvider)[SyncKeys.socket(n)] is! SyncFailed
        ? f
        : null;
  }

  static bool isValidName(String name) => RenameSocket.isValidName(name);

  Future<void> rename(SocketNumber n, String name) async {
    final session = ref.read(boardSessionProvider.notifier);
    await ref
        .read(commandSyncProvider.notifier)
        .run(
          SyncKeys.socketName(n),
          (id) => ref.read(renameSocketProvider).call(n, name, id: id),
          onConfirmed: (ack) => session.confirmSocket(
            n,
            name: name.trim(),
            atUtc: ack.confirmedAtUtc,
          ),
          onTimeout: session.refresh,
        );
  }

  void dismiss(SocketNumber n) {
    final sync = ref.read(commandSyncProvider.notifier);
    sync.dismiss(SyncKeys.socket(n));
    sync.dismiss(SyncKeys.socketName(n));
  }
}

final socketsControllerProvider =
    NotifierProvider<SocketsController, Map<int, bool>>(SocketsController.new);

final socketsViewProvider = Provider<SocketsView>((ref) {
  final session = ref.watch(boardSessionProvider);
  final sync = ref.watch(commandSyncProvider);
  final targets = ref.watch(socketsControllerProvider);
  return SocketsView(
    live: session.status.isLive,
    rows: [
      for (final s in session.sockets)
        SocketRow(
          socket: s,
          sync: sync[SyncKeys.socket(s.number)] ?? const SyncIdle(),
          nameSync: sync[SyncKeys.socketName(s.number)] ?? const SyncIdle(),
          pendingTarget: targets[s.number.value],
        ),
    ],
  );
});
