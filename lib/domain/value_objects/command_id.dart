import 'package:equatable/equatable.dart';

/// The unique id of one command sent to the board.
final class CommandId extends Equatable {
  /// Wraps an id string.
  const CommandId(this.value);

  /// The id.
  final String value;

  @override
  List<Object?> get props => [value];
}
