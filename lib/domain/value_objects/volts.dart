import 'package:equatable/equatable.dart';

/// A whole-board electrical value in volts, for display and charts only.
final class Volts extends Equatable {
  /// Creates a value; must not be negative.
  const Volts(this.value) : assert(value >= 0);

  /// The value in volts.
  final double value;

  @override
  List<Object?> get props => [value];
}
