import '../../core/clock.dart';
import '../../core/constants.dart';
import '../../core/result.dart';
import '../entities/command.dart';
import '../repositories/command_repository.dart';
import '../value_objects/command_id.dart';

/// Shared by every command use case: wraps a payload in a [Command] and
/// sends it once with the standard timeout.
abstract base class SendCommand {
  /// Creates the sender.
  const SendCommand(
    this.commands,
    this.clock, {
    this.timeout = kCommandTimeout,
  });

  /// Where commands go.
  final CommandRepository commands;

  /// Time source for createdAt.
  final Clock clock;

  /// How long to wait for the board.
  final Duration timeout;

  /// Builds and executes the command.
  Future<Result<Acknowledged>> send(CommandId id, CommandPayload payload) =>
      commands.execute(
        Command(id: id, payload: payload, createdAtUtc: clock.nowUtc()),
        timeout: timeout,
      );
}
