import '../../core/result.dart';
import '../entities/command.dart';

/// The only way to change anything on the board.
abstract interface class CommandRepository {
  /// Completes when the board acknowledges, or with a failure. Never retries.
  Future<Result<Acknowledged>> execute(
    Command command, {
    required Duration timeout,
  });
}
