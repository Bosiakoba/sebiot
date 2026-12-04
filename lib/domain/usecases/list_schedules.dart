import '../../core/result.dart';
import '../entities/schedule.dart';
import '../repositories/schedule_repository.dart';

/// Schedules and countdowns together.
final class TimersSnapshot {
  /// Creates the value.
  const TimersSnapshot({required this.schedules, required this.countdowns});

  /// All schedules.
  final List<Schedule> schedules;

  /// Active countdowns.
  final List<Countdown> countdowns;
}

/// Loads schedules and countdowns.
final class ListSchedules {
  /// Creates the use case.
  const ListSchedules(this._schedules);
  final ScheduleRepository _schedules;

  /// Loads both.
  Future<Result<TimersSnapshot>> call() async {
    final s = await _schedules.list();
    if (s case Err(:final failure)) return Err(failure);
    final c = await _schedules.countdowns();
    if (c case Err(:final failure)) return Err(failure);
    return Ok(
      TimersSnapshot(schedules: s.valueOrNull!, countdowns: c.valueOrNull!),
    );
  }
}
