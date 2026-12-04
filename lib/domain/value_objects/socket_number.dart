import 'package:equatable/equatable.dart';

/// One of the board's four sockets. Only 1 to 4 can exist.
final class SocketNumber extends Equatable {
  const SocketNumber._(this.value);

  /// Socket 1.
  static const one = SocketNumber._(1);

  /// Socket 2.
  static const two = SocketNumber._(2);

  /// Socket 3.
  static const three = SocketNumber._(3);

  /// Socket 4.
  static const four = SocketNumber._(4);

  /// All four sockets in order.
  static const all = [one, two, three, four];

  /// The socket for [n], or null outside 1 to 4.
  static SocketNumber? tryFrom(int n) => (n >= 1 && n <= 4) ? all[n - 1] : null;

  /// The socket's number, 1 to 4.
  final int value;

  @override
  List<Object?> get props => [value];
}
