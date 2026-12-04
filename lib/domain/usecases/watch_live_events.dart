import '../entities/live_event.dart';
import '../repositories/live_repository.dart';

/// Thin pass-through to the live stream.
final class WatchLiveEvents {
  /// Creates the use case.
  const WatchLiveEvents(this._live);
  final LiveRepository _live;

  /// The stream.
  Stream<LiveEvent> call() => _live.watch();
}
