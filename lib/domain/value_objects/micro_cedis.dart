import 'package:equatable/equatable.dart';

/// Money as an integer count of micro-cedis: 1 GH₵ = 1,000,000 and
/// 1 pesewa = 10,000.
final class MicroCedis extends Equatable {
  /// Creates an amount; must not be negative.
  const MicroCedis(this.value) : assert(value >= 0);

  /// Nothing.
  static const zero = MicroCedis(0);

  /// Micro-cedis.
  final int value;

  /// Rounded half up to whole pesewas, for display only.
  int get pesewas => (value + 5000) ~/ 10000;

  /// Sum of two amounts.
  MicroCedis operator +(MicroCedis other) => MicroCedis(value + other.value);

  @override
  List<Object?> get props => [value];
}
