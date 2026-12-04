import '../../core/failure.dart';
import '../../core/result.dart';
import '../entities/command.dart';
import '../entities/schedule.dart';
import '../services/schedule_validator.dart';
import '../value_objects/command_id.dart';
import 'send_command.dart';

/// Creates, edits, enables or disables a schedule on the board.
final class SaveSchedule extends SendCommand {
  /// Creates the use case.
  const SaveSchedule(
    super.commands,
    super.clock, {
    super.timeout,
    this.validator = const ScheduleValidator(),
  });

  /// The validator.
  final ScheduleValidator validator;

  /// Validates against [existing], then sends. An invalid schedule gives a
  /// [ValidationFailure] whose message is the [ScheduleIssue] name.
  Future<Result<Acknowledged>> call(
    Schedule schedule, {
    required List<Schedule> existing,
    required CommandId id,
  }) async {
    final issue = validator.check(schedule, existing);
    if (issue != null) return Err(ValidationFailure(issue.name));
    return send(id, SaveScheduleCommand(schedule.copyWith(confirmed: false)));
  }
}
