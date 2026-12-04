import '../../core/constants.dart';
import '../entities/schedule.dart';

/// Why a schedule is invalid. The presentation layer words each one.
enum ScheduleIssue {
  /// No day chosen.
  noDays,

  /// On and off times are equal.
  sameTimes,

  /// The socket already holds the maximum number of schedules.
  tooMany,
}

/// Checks a schedule against the rules in section 10.6.
final class ScheduleValidator {
  /// Creates the validator.
  const ScheduleValidator({this.maxPerSocket = kMaxSchedulesPerSocket});

  /// Limit per socket.
  final int maxPerSocket;

  /// The first issue with [schedule], or null if it can be saved.
  /// [existing] is every schedule on the board.
  ScheduleIssue? check(Schedule schedule, List<Schedule> existing) {
    if (schedule.days.isEmpty) return ScheduleIssue.noDays;
    if (schedule.onAt == schedule.offAt) return ScheduleIssue.sameTimes;
    final others = existing.where(
      (s) => s.socket == schedule.socket && s.id != schedule.id,
    );
    if (others.length >= maxPerSocket) return ScheduleIssue.tooMany;
    return null;
  }
}
