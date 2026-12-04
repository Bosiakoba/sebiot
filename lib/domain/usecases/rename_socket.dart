import '../../core/constants.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../entities/command.dart';
import '../value_objects/command_id.dart';
import '../value_objects/socket_number.dart';
import 'send_command.dart';

/// Renames a socket on the board.
final class RenameSocket extends SendCommand {
  /// Creates the use case.
  const RenameSocket(super.commands, super.clock, {super.timeout});

  /// True when the trimmed [name] is 1 to 24 characters.
  static bool isValidName(String name) {
    final n = name.trim().length;
    return n >= kSocketNameMinLength && n <= kSocketNameMaxLength;
  }

  /// Trims and validates, then sends. A bad name gives a
  /// [ValidationFailure] with message "name".
  Future<Result<Acknowledged>> call(
    SocketNumber socket,
    String name, {
    required CommandId id,
  }) async {
    if (!isValidName(name)) return const Err(ValidationFailure('name'));
    return send(id, RenameSocketCommand(socket: socket, name: name.trim()));
  }
}
