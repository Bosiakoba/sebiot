import '../../core/result.dart';
import '../entities/power_event.dart';
import '../repositories/event_repository.dart';
import '../services/event_merger.dart';

/// Loads the outage log and merges it with what is already held.
final class ListPowerEvents {
  /// Creates the use case.
  const ListPowerEvents(this._events, {this.merger = const EventMerger()});
  final EventRepository _events;

  /// The merger.
  final EventMerger merger;

  /// Events newest first.
  Future<Result<List<PowerEvent>>> call({
    List<PowerEvent> held = const [],
    DateTime? sinceUtc,
  }) async {
    final r = await _events.list(sinceUtc: sinceUtc);
    return r.when(
      ok: (incoming) => Ok(merger.merge(held, incoming)),
      err: Err.new,
    );
  }
}
