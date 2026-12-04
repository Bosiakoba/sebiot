import 'package:equatable/equatable.dart';

import '../value_objects/socket_number.dart';

/// A socket's relay state as the board last reported it.
enum SwitchState {
  /// Relay closed.
  on,

  /// Relay open.
  off,

  /// Not reported.
  unknown,
}

/// One socket as the board last confirmed it. The pending target lives in
/// the application layer, never here.
final class SocketUnit extends Equatable {
  /// Creates a socket record.
  const SocketUnit({
    required this.number,
    required this.name,
    required this.confirmed,
    required this.lastConfirmedUtc,
  });

  /// Which socket.
  final SocketNumber number;

  /// Owner-editable appliance label, 1 to 24 characters.
  final String name;

  /// The last state the board acknowledged.
  final SwitchState confirmed;

  /// When the board last acknowledged a state.
  final DateTime? lastConfirmedUtc;

  /// A copy with some fields replaced.
  SocketUnit copyWith({
    String? name,
    SwitchState? confirmed,
    DateTime? lastConfirmedUtc,
  }) => SocketUnit(
    number: number,
    name: name ?? this.name,
    confirmed: confirmed ?? this.confirmed,
    lastConfirmedUtc: lastConfirmedUtc ?? this.lastConfirmedUtc,
  );

  @override
  List<Object?> get props => [number, name, confirmed, lastConfirmedUtc];
}
