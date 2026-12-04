import '../../core/result.dart';
import '../entities/command.dart';
import '../value_objects/command_id.dart';
import 'send_command.dart';

/// Deletes a schedule from the board.
final class RemoveSchedule extends SendCommand {
  /// Creates the use case.
  const RemoveSchedule(super.commands, super.clock, {super.timeout});

  /// Sends the delete.
  Future<Result<Acknowledged>> call(
    String scheduleId, {
    required CommandId id,
  }) => send(id, RemoveScheduleCommand(scheduleId));
}
