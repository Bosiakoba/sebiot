import 'package:equatable/equatable.dart';

import '../value_objects/socket_number.dart';
import 'socket_unit.dart';

/// Days of the week, Monday first.
enum Weekday {
  /// Monday.
  mon,

  /// Tuesday.
  tue,

  /// Wednesday.
  wed,

  /// Thursday.
  thu,

  /// Friday.
  fri,

  /// Saturday.
  sat,

  /// Sunday.
  sun,
}

/// A wall-clock time of day.
final class TimeOfDayValue extends Equatable {
  /// Creates a time; hour 0 to 23 and minute 0 to 59.
  const TimeOfDayValue(this.hour, this.minute)
    : assert(hour >= 0 && hour <= 23),
      assert(minute >= 0 && minute <= 59);

  /// Hour, 0 to 23.
  final int hour;

  /// Minute, 0 to 59.
  final int minute;

  /// Minutes since midnight.
  int get minutesOfDay => hour * 60 + minute;

  @override
  List<Object?> get props => [hour, minute];
}

/// A daily on and off window for one socket.
final class Schedule extends Equatable {
  /// Creates a schedule.
  const Schedule({
    required this.id,
    required this.socket,
    required this.days,
    required this.onAt,
    required this.offAt,
    required this.enabled,
    required this.confirmed,
  });

  /// Schedule id.
  final String id;

  /// The socket it switches.
  final SocketNumber socket;

  /// Days it runs; must not be empty.
  final Set<Weekday> days;

  /// Switch-on time.
  final TimeOfDayValue onAt;

  /// Switch-off time; earlier than [onAt] ends the next day.
  final TimeOfDayValue offAt;

  /// Whether it is active.
  final bool enabled;

  /// True only after the board acknowledged this version.
  final bool confirmed;

  /// True when the window ends the next day.
  bool get isOvernight => offAt.minutesOfDay < onAt.minutesOfDay;

  /// A copy with some fields replaced.
  Schedule copyWith({
    SocketNumber? socket,
    Set<Weekday>? days,
    TimeOfDayValue? onAt,
    TimeOfDayValue? offAt,
    bool? enabled,
    bool? confirmed,
  }) => Schedule(
    id: id,
    socket: socket ?? this.socket,
    days: days ?? this.days,
    onAt: onAt ?? this.onAt,
    offAt: offAt ?? this.offAt,
    enabled: enabled ?? this.enabled,
    confirmed: confirmed ?? this.confirmed,
  );

  @override
  List<Object?> get props => [
    id,
    socket,
    days,
    onAt,
    offAt,
    enabled,
    confirmed,
  ];
}

/// A one-off timer: switch a socket to a state at a time.
final class Countdown extends Equatable {
  /// Creates a countdown; [target] is on or off, never unknown.
  const Countdown({
    required this.socket,
    required this.target,
    required this.endsAtUtc,
  }) : assert(target != SwitchState.unknown);

  /// Which socket.
  final SocketNumber socket;

  /// The state it switches to.
  final SwitchState target;

  /// When it fires.
  final DateTime endsAtUtc;

  @override
  List<Object?> get props => [socket, target, endsAtUtc];
}
