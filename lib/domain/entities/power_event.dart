import 'package:equatable/equatable.dart';

/// One mains outage episode.
final class PowerEvent extends Equatable {
  /// Creates an event.
  const PowerEvent({
    required this.id,
    required this.outageStartUtc,
    required this.restoredUtc,
    required this.bufferedOnBoard,
    required this.syncedAtUtc,
  });

  /// Created by the board; stable across retries; the de-duplication key.
  final String id;

  /// When mains was lost, as the board timestamped it.
  final DateTime outageStartUtc;

  /// When mains returned; null while the outage is ongoing.
  final DateTime? restoredUtc;

  /// True if the board stored it while offline.
  final bool bufferedOnBoard;

  /// When the backend received it.
  final DateTime? syncedAtUtc;

  /// True while mains is still off.
  bool get isOngoing => restoredUtc == null;

  /// Outage length, once restored.
  Duration? get duration => restoredUtc?.difference(outageStartUtc);

  @override
  List<Object?> get props => [
    id,
    outageStartUtc,
    restoredUtc,
    bufferedOnBoard,
    syncedAtUtc,
  ];
}
