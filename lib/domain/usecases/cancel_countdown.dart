import '../../core/result.dart';
import '../entities/command.dart';
import '../value_objects/command_id.dart';
import '../value_objects/socket_number.dart';
import 'send_command.dart';

/// Cancels a socket's countdown.
final class CancelCountdown extends SendCommand {
  /// Creates the use case.
  const CancelCountdown(super.commands, super.clock, {super.timeout});

  /// Sends the cancel.
  Future<Result<Acknowledged>> call(
    SocketNumber socket, {
    required CommandId id,
  }) => send(id, CancelCountdownCommand(socket));
}
