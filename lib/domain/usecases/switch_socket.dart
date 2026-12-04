import '../../core/result.dart';
import '../entities/command.dart';
import '../value_objects/command_id.dart';
import '../value_objects/socket_number.dart';
import 'send_command.dart';

/// Switches one socket. Never touches UI state.
final class SwitchSocket extends SendCommand {
  /// Creates the use case.
  const SwitchSocket(super.commands, super.clock, {super.timeout});

  /// Sends the switch command with [id].
  Future<Result<Acknowledged>> call(
    SocketNumber socket, {
    required bool on,
    required CommandId id,
  }) => send(id, SwitchSocketCommand(socket: socket, on: on));
}
