import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../../domain/usecases/pair_board.dart';
import '../../shared/application/session_controller.dart';
import '../../shared/providers.dart';

/// Pairing screen state.
final class PairingState {
  const PairingState({this.submitting = false, this.failure});
  final bool submitting;
  final Failure? failure;
}

class PairingController extends Notifier<PairingState> {
  @override
  PairingState build() => const PairingState();

  static bool isValidShape(String code) => PairBoard.isValidShape(code);

  /// Pairs. Returns true on success; the caller then asks about
  /// notifications before the session moves to the Dashboard.
  Future<bool> submit(String code) async {
    if (state.submitting) return false;
    state = const PairingState(submitting: true);
    final r = await ref.read(pairBoardProvider).call(code);
    if (!ref.mounted) return false;
    state = PairingState(failure: r.failureOrNull);
    return r is Ok;
  }

  /// Null while the owner has not decided about notifications.
  Future<bool?> notificationsDecided() async =>
      (await ref.read(pushRepositoryProvider).permissionDecided()).valueOrNull;

  Future<void> answerNotifications({required bool allow}) async {
    final push = ref.read(pushRepositoryProvider);
    if (allow) {
      final granted = await push.requestPermission();
      if (granted.valueOrNull == true) await push.registerDevice();
    } else {
      await push.declinePermission();
    }
  }

  /// Moves the session on to the Dashboard.
  Future<void> finish() async {
    final board = await ref.read(boardRepositoryProvider).getBoard();
    final b = board.valueOrNull;
    if (b != null) ref.read(sessionProvider.notifier).paired(b);
  }
}

final pairingControllerProvider =
    NotifierProvider.autoDispose<PairingController, PairingState>(
      PairingController.new,
    );
