import '../../core/result.dart';
import '../entities/board.dart';
import '../entities/reading.dart';
import '../entities/socket_unit.dart';
import '../repositories/board_repository.dart';
import '../repositories/reading_repository.dart';

/// The board, its four sockets and the latest reading together.
final class BoardSnapshot {
  /// Creates a snapshot.
  const BoardSnapshot({
    required this.board,
    required this.sockets,
    required this.latestReading,
  });

  /// The board, null if none is paired.
  final Board? board;

  /// The sockets, ordered 1 to 4.
  final List<SocketUnit> sockets;

  /// The latest reading, if any exists.
  final Reading? latestReading;
}

/// Loads the Dashboard snapshot.
final class GetBoardSnapshot {
  /// Creates the use case.
  const GetBoardSnapshot(this._boards, this._readings);
  final BoardRepository _boards;
  final ReadingRepository _readings;

  /// Loads all three; fails if any call fails.
  Future<Result<BoardSnapshot>> call() async {
    final board = await _boards.getBoard();
    if (board case Err(:final failure)) return Err(failure);
    final b = board.valueOrNull;
    if (b == null) {
      return const Ok(
        BoardSnapshot(board: null, sockets: [], latestReading: null),
      );
    }
    final sockets = await _boards.getSockets();
    if (sockets case Err(:final failure)) return Err(failure);
    final reading = await _readings.latest();
    if (reading case Err(:final failure)) return Err(failure);
    final ordered = [...sockets.valueOrNull!]
      ..sort((a, c) => a.number.value.compareTo(c.number.value));
    return Ok(
      BoardSnapshot(
        board: b,
        sockets: ordered,
        latestReading: reading.valueOrNull,
      ),
    );
  }
}
