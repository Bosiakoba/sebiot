import '../entities/live_event.dart';

/// Pushed updates. Reconnects by itself and emits LiveConnectionChanged.
abstract interface class LiveRepository {
  /// Never throws.
  Stream<LiveEvent> watch();
}
