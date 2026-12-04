import '../../core/constants.dart';
import '../../core/result.dart';
import '../entities/power_event.dart';

/// The outage log.
abstract interface class EventRepository {
  /// Events newest first.
  Future<Result<List<PowerEvent>>> list({
    DateTime? sinceUtc,
    int limit = kEventsShown,
  });
}
