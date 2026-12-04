import '../../core/constants.dart';
import '../entities/power_event.dart';

/// Merges buffered and live outage events without duplicates.
final class EventMerger {
  /// Creates the merger.
  const EventMerger();

  /// Matches by id (incoming wins), sorts newest first and cuts to [limit].
  /// Idempotent: merging the same incoming list twice changes nothing.
  List<PowerEvent> merge(
    List<PowerEvent> cached,
    List<PowerEvent> incoming, {
    int limit = kEventsShown,
  }) {
    final byId = <String, PowerEvent>{for (final e in cached) e.id: e};
    for (final e in incoming) {
      byId[e.id] = e;
    }
    final out = byId.values.toList()
      ..sort((a, b) {
        final byTime = b.outageStartUtc.compareTo(a.outageStartUtc);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    return out.length > limit ? out.sublist(0, limit) : out;
  }
}
