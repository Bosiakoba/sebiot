import 'package:equatable/equatable.dart';

/// Energy as an integer count of watt-hours (the PZEM-004T resolution).
final class WattHours extends Equatable {
  /// Creates an energy value; must not be negative.
  const WattHours(this.value) : assert(value >= 0);

  /// No energy.
  static const zero = WattHours(0);

  /// Watt-hours.
  final int value;

  /// For display only, never for cost.
  double get kilowattHours => value / 1000;

  /// Sum of two energies.
  WattHours operator +(WattHours other) => WattHours(value + other.value);

  /// Energy used between two meter readings. If the later value is smaller,
  /// the meter counter was reset, so the later value is the whole consumption.
  static WattHours consumed({required WattHours from, required WattHours to}) =>
      to.value >= from.value ? WattHours(to.value - from.value) : to;

  @override
  List<Object?> get props => [value];
}
