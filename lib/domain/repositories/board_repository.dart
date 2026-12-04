import '../../core/result.dart';
import '../entities/board.dart';
import '../entities/socket_unit.dart';

/// The paired board.
abstract interface class BoardRepository {
  /// Binds the board with [pairingCode] to the signed-in account.
  Future<Result<Board>> pair({required String pairingCode});

  /// The paired board, or null if none is paired.
  Future<Result<Board?>> getBoard();

  /// The four sockets.
  Future<Result<List<SocketUnit>>> getSockets();

  /// Unbinds the board.
  Future<Result<void>> unpair();
}
