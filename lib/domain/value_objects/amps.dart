import 'package:equatable/equatable.dart';

/// A whole-board electrical value in amps, for display and charts only.
final class Amps extends Equatable {
  /// Creates a value; must not be negative.
  const Amps(this.value) : assert(value >= 0);

  /// The value in amps.
  final double value;

  @override
  List<Object?> get props => [value];
}
