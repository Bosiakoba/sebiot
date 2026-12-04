import 'package:equatable/equatable.dart';

/// What the board does to its sockets when mains power returns.
enum RestorationPolicy {
  /// Policy 1: restore each socket to its state before the outage.
  restorePrevious(1),

  /// Policy 2: keep every socket off until the owner switches it on.
  keepOff(2);

  const RestorationPolicy(this.code);

  /// The number used on the wire.
  final int code;

  /// The policy for [code], or null if unknown.
  static RestorationPolicy? tryFrom(int code) {
    for (final p in values) {
      if (p.code == code) return p;
    }
    return null;
  }
}

/// The paired smart extension board.
final class Board extends Equatable {
  /// Creates a board record.
  const Board({
    required this.id,
    required this.name,
    required this.isReachable,
    required this.lastSeenUtc,
    required this.mainsPresent,
    required this.policy,
  });

  /// Board id.
  final String id;

  /// Display name.
  final String name;

  /// The backend currently holds a live link to the board.
  final bool isReachable;

  /// When the backend last heard from the board.
  final DateTime? lastSeenUtc;

  /// Whether 230 V is present; null means unknown.
  final bool? mainsPresent;

  /// The confirmed restoration policy.
  final RestorationPolicy policy;

  /// A copy with some fields replaced.
  Board copyWith({
    String? name,
    bool? isReachable,
    DateTime? lastSeenUtc,
    bool? mainsPresent,
    RestorationPolicy? policy,
  }) => Board(
    id: id,
    name: name ?? this.name,
    isReachable: isReachable ?? this.isReachable,
    lastSeenUtc: lastSeenUtc ?? this.lastSeenUtc,
    mainsPresent: mainsPresent ?? this.mainsPresent,
    policy: policy ?? this.policy,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    isReachable,
    lastSeenUtc,
    mainsPresent,
    policy,
  ];
}
