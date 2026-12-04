import 'package:equatable/equatable.dart';

import '../value_objects/amps.dart';
import '../value_objects/volts.dart';
import '../value_objects/watt_hours.dart';
import '../value_objects/watts.dart';

/// Whole-board values at one instant. Nothing here belongs to one socket.
final class Reading extends Equatable {
  /// Creates a reading.
  const Reading({
    required this.timestampUtc,
    required this.vrms,
    required this.irms,
    required this.activePower,
    required this.totalEnergy,
  });

  /// When the meter took the reading.
  final DateTime timestampUtc;

  /// RMS voltage of the incoming feed.
  final Volts vrms;

  /// RMS current through the whole board.
  final Amps irms;

  /// Active power of the whole board.
  final Watts activePower;

  /// The meter's cumulative counter.
  final WattHours totalEnergy;

  @override
  List<Object?> get props => [
    timestampUtc,
    vrms,
    irms,
    activePower,
    totalEnergy,
  ];
}

/// One bar in a history chart.
final class ReadingBucket extends Equatable {
  /// Creates a bucket.
  const ReadingBucket({
    required this.startUtc,
    required this.energy,
    required this.averagePower,
    required this.peakPower,
  });

  /// Start of the bucket.
  final DateTime startUtc;

  /// Energy consumed inside the bucket.
  final WattHours energy;

  /// Average whole-board power.
  final Watts averagePower;

  /// Peak whole-board power.
  final Watts peakPower;

  @override
  List<Object?> get props => [startUtc, energy, averagePower, peakPower];
}
