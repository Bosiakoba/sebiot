import 'package:equatable/equatable.dart';

/// A whole-board electrical value in watts, for display and charts only.
final class Watts extends Equatable {
  /// Creates a value; must not be negative.
  const Watts(this.value) : assert(value >= 0);

  /// The value in watts.
  final double value;

  @override
  List<Object?> get props => [value];
}
