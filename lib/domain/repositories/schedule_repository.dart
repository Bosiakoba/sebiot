import '../../core/result.dart';
import '../entities/schedule.dart';

/// Schedules and countdowns held on the board.
abstract interface class ScheduleRepository {
  /// All schedules.
  Future<Result<List<Schedule>>> list();

  /// Active countdowns.
  Future<Result<List<Countdown>>> countdowns();
}
