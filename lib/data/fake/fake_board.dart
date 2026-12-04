import '../../domain/entities/board.dart';
import '../../domain/entities/power_event.dart';
import '../../domain/entities/schedule.dart';
import '../../domain/entities/socket_unit.dart';
import '../../domain/entities/tariff.dart';
import '../../domain/value_objects/socket_number.dart';

/// One hour of simulated history.
final class FakeHour {
  FakeHour({required this.wattHours, required this.peakW});
  double wattHours;
  double peakW;
}

/// The simulated board's state. Mutable on purpose: it is the "hardware".
final class FakeBoard {
  FakeBoard({required DateTime nowUtc}) : lastSeenUtc = nowUtc;

  /// Default appliance loads in watts (master prompt 11.6).
  static const loadsW = {1: 150.0, 2: 60.0, 3: 900.0, 4: 15.0};

  String id = 'brd_01';
  String name = 'Living room board';
  bool paired = false;
  bool mainsPresent = true;
  DateTime lastSeenUtc;
  RestorationPolicy policy = RestorationPolicy.restorePrevious;
  Tariff? tariff;

  final Map<int, SwitchState> states = {
    1: SwitchState.on,
    2: SwitchState.on,
    3: SwitchState.off,
    4: SwitchState.off,
  };
  final Map<int, String> names = {
    1: 'Socket 1',
    2: 'Socket 2',
    3: 'Socket 3',
    4: 'Socket 4',
  };
  final Map<int, DateTime?> confirmedAt = {1: null, 2: null, 3: null, 4: null};

  /// Socket states saved when an outage starts (policy 1 restores them).
  Map<int, SwitchState> beforeOutage = {};

  final Map<String, Schedule> schedules = {};
  final Map<int, Countdown> countdowns = {};

  /// Events by id. Buffered ones wait in [unsynced] until the board is online.
  final Map<String, PowerEvent> events = {};
  final Set<String> unsynced = {};

  /// Simulated energy counter in Wh (double internally; the meter reports
  /// whole Wh).
  double totalWh = 184220;

  /// Hourly history keyed by the hour's UTC start.
  final Map<DateTime, FakeHour> hours = {};

  Board toBoard({required bool reachable}) => Board(
    id: id,
    name: name,
    isReachable: reachable,
    lastSeenUtc: lastSeenUtc,
    mainsPresent: mainsPresent,
    policy: policy,
  );

  SocketUnit socket(int n) => SocketUnit(
    number: SocketNumber.tryFrom(n)!,
    name: names[n]!,
    confirmed: states[n]!,
    lastConfirmedUtc: confirmedAt[n],
  );

  List<SocketUnit> get sockets => [for (var n = 1; n <= 4; n++) socket(n)];

  double get loadW {
    if (!mainsPresent) return 0;
    var w = 0.0;
    states.forEach((n, s) {
      if (s == SwitchState.on) w += loadsW[n]!;
    });
    return w;
  }
}
