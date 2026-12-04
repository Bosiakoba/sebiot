import 'dart:async';
import 'dart:math';

import '../../core/clock.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../../core/time_format.dart';
import '../../domain/entities/board.dart';
import '../../domain/entities/command.dart';
import '../../domain/entities/live_event.dart';
import '../../domain/entities/power_event.dart';
import '../../domain/entities/reading.dart';
import '../../domain/entities/schedule.dart';
import '../../domain/entities/socket_unit.dart';
import '../../domain/entities/tariff.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/board_repository.dart';
import '../../domain/repositories/command_repository.dart';
import '../../domain/repositories/event_repository.dart';
import '../../domain/repositories/live_repository.dart';
import '../../domain/repositories/push_repository.dart';
import '../../domain/repositories/reading_repository.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/simulator_controls.dart';
import '../../domain/value_objects/amps.dart';
import '../../domain/value_objects/volts.dart';
import '../../domain/value_objects/watt_hours.dart';
import '../../domain/value_objects/watts.dart';
import 'fake_board.dart';
import 'scenarios.dart';

/// The in-memory backend and board simulator used by the dev flavour and
/// by tests. It implements [SimulatorControls]; the repository interfaces
/// are implemented by the thin classes at the end of this file.
final class FakeBackend implements SimulatorControls {
  FakeBackend({
    Clock clock = const SystemClock(),
    Random? random,
    this.readingInterval = const Duration(seconds: 2),
    this.latency = const Duration(milliseconds: 250),
    this.stabilityWindow = const Duration(seconds: 2),
    this._ackDelay = const Duration(milliseconds: 600),
    this._signedIn = false,
    bool paired = false,
    bool seeded = true,
  }) : _clock = clock,
       _random = random ?? Random(),
       board = FakeBoard(nowUtc: clock.nowUtc()) {
    board.paired = paired;
    if (seeded) FakeScenarios.seed(board, clock.nowUtc());
    _latest = seeded ? _makeReading() : null;
    _ticker = Timer.periodic(readingInterval, (_) => _tick());
  }

  final Clock _clock;
  final Random _random;

  /// Telemetry interval.
  final Duration readingInterval;

  /// Simulated network latency for reads.
  final Duration latency;

  /// How long mains must be stable before restoration applies.
  final Duration stabilityWindow;

  /// The simulated hardware.
  final FakeBoard board;

  final _live = StreamController<LiveEvent>.broadcast();
  final _signedInChanges = StreamController<bool>.broadcast();
  final List<Timer> _timers = [];
  late final Timer _ticker;

  Duration _ackDelay;
  bool _rejectNext = false;
  bool _boardOnline = true;
  bool _serviceReachable = true;
  bool _signedIn;
  bool _telemetryPaused = false;
  bool? _pushAllowed;
  Reading? _latest;
  DateTime? _lastTick;
  int _eventCounter = 9000;

  DateTime get _now => _clock.nowUtc();

  /// Stops every timer. Call when the app or a test is done.
  void dispose() {
    _ticker.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    unawaited(_live.close());
    unawaited(_signedInChanges.close());
  }

  // ---------------------------------------------------------------- live

  void _emit(LiveEvent e) {
    if (_serviceReachable && !_live.isClosed) _live.add(e);
  }

  /// Emits a board record only if the board can reach the backend.
  void _emitBoard() {
    if (board.paired) {
      _emit(BoardChanged(board.toBoard(reachable: _boardOnline)));
    }
  }

  void _emitSocket(int n) {
    if (_boardOnline) _emit(SocketChanged(board.socket(n)));
  }

  Stream<LiveEvent> watch() async* {
    yield LiveConnectionChanged(connected: _serviceReachable);
    yield* _live.stream;
  }

  Reading _makeReading() {
    final p = board.loadW == 0
        ? 0.0
        : board.loadW * (1 + (_random.nextDouble() - 0.5) * 0.1);
    final v = board.mainsPresent ? 230 + (_random.nextDouble() - 0.5) * 6 : 0.0;
    final i = v == 0 ? 0.0 : p / (v * 0.92);
    return Reading(
      timestampUtc: _now,
      vrms: Volts(v),
      irms: Amps(i),
      activePower: Watts(p),
      totalEnergy: WattHours(board.totalWh.floor()),
    );
  }

  void _tick() {
    final now = _now;
    final last = _lastTick ?? now;
    _lastTick = now;
    // The meter keeps counting whether or not anyone is listening.
    final hoursElapsed = now.difference(last).inMilliseconds / 3600000;
    final wh = board.loadW * hoursElapsed;
    board.totalWh += wh;
    final hourKey = DateTime.utc(now.year, now.month, now.day, now.hour);
    final h = board.hours.putIfAbsent(
      hourKey,
      () => FakeHour(wattHours: 0, peakW: 0),
    );
    h.wattHours += wh;
    h.peakW = max(h.peakW, board.loadW);

    if (!board.paired || !_boardOnline) return;
    board.lastSeenUtc = now;
    if (_telemetryPaused) {
      _emitBoard(); // heartbeat only, no readings
      return;
    }
    _latest = _makeReading();
    _emit(ReadingReceived(_latest!));
  }

  // ------------------------------------------------------------ helpers

  Future<Result<T>> _read<T>(T Function() value) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!_serviceReachable) {
      return const Err(NetworkFailure('service unreachable'));
    }
    if (!_signedIn) return const Err(UnauthorisedFailure('signed out'));
    return Ok(value());
  }

  void _later(Duration d, void Function() f) {
    late final Timer t;
    t = Timer(d, () {
      _timers.remove(t);
      f();
    });
    _timers.add(t);
  }

  // ------------------------------------------------------------ commands

  Future<Result<Acknowledged>> execute(
    Command command, {
    required Duration timeout,
  }) async {
    if (!_serviceReachable) {
      return const Err(NetworkFailure('service unreachable'));
    }
    if (!_boardOnline || !board.paired) {
      return const Err(BoardOfflineFailure('board offline'));
    }
    final reject = _rejectNext;
    _rejectNext = false;
    final done = Completer<Result<Acknowledged>>();
    _later(_ackDelay, () {
      final Result<Acknowledged> r;
      if (reject) {
        r = Err(RejectedFailure('rejected by simulator', _rejectCode(command)));
      } else {
        final refusal = _apply(command.payload);
        r = refusal == null
            ? Ok(Acknowledged(_now))
            : Err(RejectedFailure('board refused', refusal));
      }
      if (!done.isCompleted) done.complete(r);
    });
    _later(timeout, () {
      if (!done.isCompleted) {
        done.complete(const Err(TimeoutFailure('no acknowledgement')));
      }
    });
    return done.future;
  }

  String _rejectCode(Command c) => switch (c.payload) {
    SaveScheduleCommand() => 'invalid_schedule',
    SwitchSocketCommand() => 'socket_fault',
    _ => 'refused',
  };

  /// Applies a payload on the "hardware". Returns a rejection code or null.
  String? _apply(CommandPayload p) {
    final now = _now;
    switch (p) {
      case SwitchSocketCommand(:final socket, :final on):
        if (on && !board.mainsPresent) return 'mains_off';
        board.states[socket.value] = on ? SwitchState.on : SwitchState.off;
        board.confirmedAt[socket.value] = now;
        if (on) _telemetryPaused = false;
        _emitSocket(socket.value);
      case RenameSocketCommand(:final socket, :final name):
        board.names[socket.value] = name;
        _emitSocket(socket.value);
      case SetPolicyCommand(:final policy):
        board.policy = policy;
        _emitBoard();
      case SetTariffCommand(:final tariff):
        board.tariff = tariff;
      case SaveScheduleCommand(:final schedule):
        board.schedules[schedule.id] = schedule.copyWith(confirmed: true);
      case RemoveScheduleCommand(:final scheduleId):
        board.schedules.remove(scheduleId);
      case SetCountdownCommand(:final countdown):
        board.countdowns[countdown.socket.value] = countdown;
        _later(countdown.endsAtUtc.difference(now), () {
          final current = board.countdowns[countdown.socket.value];
          if (current != countdown) return;
          board.countdowns.remove(countdown.socket.value);
          if (countdown.target == SwitchState.on && !board.mainsPresent) return;
          board.states[countdown.socket.value] = countdown.target;
          board.confirmedAt[countdown.socket.value] = _now;
          _emitSocket(countdown.socket.value);
        });
      case CancelCountdownCommand(:final socket):
        board.countdowns.remove(socket.value);
    }
    return null;
  }

  // ------------------------------------------------- SimulatorControls

  @override
  Duration get ackDelay => _ackDelay;
  @override
  set ackDelay(Duration value) => _ackDelay = value;

  @override
  void rejectNextCommand() => _rejectNext = true;

  @override
  bool get boardOnline => _boardOnline;
  @override
  set boardOnline(bool value) {
    if (_boardOnline == value) return;
    _boardOnline = value;
    if (value) {
      board.lastSeenUtc = _now;
      _flushBuffered();
    }
    _emitBoard();
  }

  void _flushBuffered() {
    final now = _now;
    for (final id in board.unsynced.toList()) {
      final e = board.events[id]!;
      final synced = PowerEvent(
        id: e.id,
        outageStartUtc: e.outageStartUtc,
        restoredUtc: e.restoredUtc,
        bufferedOnBoard: true,
        syncedAtUtc: now,
      );
      board.events[id] = synced;
      board.unsynced.remove(id);
      _emit(PowerEventReceived(synced));
    }
  }

  @override
  bool get serviceReachable => _serviceReachable;
  @override
  set serviceReachable(bool value) {
    if (_serviceReachable == value) return;
    if (!value) _live.add(const LiveConnectionChanged(connected: false));
    _serviceReachable = value;
    if (value) _emit(const LiveConnectionChanged(connected: true));
  }

  @override
  bool get mainsPresent => board.mainsPresent;

  @override
  void startOutage() {
    if (!board.mainsPresent) return;
    final now = _now;
    board.beforeOutage = Map.of(board.states);
    board.mainsPresent = false;
    for (var n = 1; n <= 4; n++) {
      board.states[n] = SwitchState.off;
      board.confirmedAt[n] = now;
      _emitSocket(n);
    }
    final e = PowerEvent(
      id: 'evt_${++_eventCounter}',
      outageStartUtc: now,
      restoredUtc: null,
      bufferedOnBoard: !_boardOnline,
      syncedAtUtc: _boardOnline ? now : null,
    );
    _recordEvent(e);
    _emitBoard();
  }

  void _recordEvent(PowerEvent e) {
    board.events[e.id] = e;
    if (_boardOnline) {
      _emit(PowerEventReceived(e));
    } else {
      board.unsynced.add(e.id);
    }
  }

  @override
  void restoreMains() {
    if (board.mainsPresent) return;
    final returnedAt = _now;
    // The board waits for a stable supply before applying the policy.
    _later(stabilityWindow, () {
      if (board.mainsPresent) return;
      board.mainsPresent = true;
      final ongoing = board.events.values.where((e) => e.isOngoing).toList();
      for (final e in ongoing) {
        _recordEvent(
          PowerEvent(
            id: e.id,
            outageStartUtc: e.outageStartUtc,
            restoredUtc: returnedAt,
            bufferedOnBoard: e.bufferedOnBoard || !_boardOnline,
            syncedAtUtc: _boardOnline ? _now : null,
          ),
        );
      }
      final now = _now;
      for (var n = 1; n <= 4; n++) {
        board.states[n] = board.policy == RestorationPolicy.restorePrevious
            ? board.beforeOutage[n] ?? SwitchState.off
            : SwitchState.off;
        board.confirmedAt[n] = now;
        _emitSocket(n);
      }
      _emitBoard();
    });
  }

  @override
  void addBufferedEvents() {
    final now = _now;
    for (final ago in const [Duration(hours: 5), Duration(hours: 2)]) {
      final start = now.subtract(ago);
      final e = PowerEvent(
        id: 'evt_${++_eventCounter}',
        outageStartUtc: start,
        restoredUtc: start.add(const Duration(minutes: 37)),
        bufferedOnBoard: true,
        syncedAtUtc: null,
      );
      board.events[e.id] = e;
      board.unsynced.add(e.id);
    }
    if (_boardOnline) _flushBuffered();
  }

  @override
  void expireSession() {
    _signedIn = false;
    if (!_signedInChanges.isClosed) _signedInChanges.add(false);
  }

  @override
  void resetToEmpty() {
    board
      ..hours.clear()
      ..events.clear()
      ..unsynced.clear()
      ..schedules.clear()
      ..countdowns.clear()
      ..tariff = null
      ..totalWh = 0;
    for (var n = 1; n <= 4; n++) {
      board.states[n] = SwitchState.off;
      board.names[n] = 'Socket $n';
      board.confirmedAt[n] = null;
      _emitSocket(n);
    }
    _latest = null;
    _telemetryPaused = true;
    _emitBoard();
  }

  // ------------------------------------------------------------- reads

  final Map<String, String> _accounts = {};

  Future<Result<void>> signIn(String email, String password) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!_serviceReachable) {
      return const Err(NetworkFailure('service unreachable'));
    }
    final stored = _accounts[email.toLowerCase()];
    final valid = stored != null
        ? stored == password
        : password == FakeScenarios.demoPassword && email.contains('@');
    if (!valid) {
      return const Err(UnauthorisedFailure('bad credentials'));
    }
    _signedIn = true;
    _email = email;
    _signedInChanges.add(true);
    return const Ok(null);
  }

  Future<Result<void>> signUp(String email, String password) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!_serviceReachable) {
      return const Err(NetworkFailure('service unreachable'));
    }
    final key = email.trim().toLowerCase();
    if (!key.contains('@')) {
      return const Err(ValidationFailure('Enter a valid email.'));
    }
    if (password.length < 8) {
      return const Err(
        ValidationFailure('Password must be at least 8 characters.'),
      );
    }
    if (key == 'taken@example.com' || _accounts.containsKey(key)) {
      return const Err(
        ValidationFailure('An account with that email already exists.'),
      );
    }
    _accounts[key] = password;
    _signedIn = true;
    _email = email.trim();
    _signedInChanges.add(true);
    return const Ok(null);
  }

  Future<Result<void>> sendPasswordReset(String email) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!_serviceReachable) {
      return const Err(NetworkFailure('service unreachable'));
    }
    if (!email.contains('@')) {
      return const Err(ValidationFailure('Enter a valid email.'));
    }
    return const Ok(null);
  }

  String _email = 'owner@example.com';

  Future<Result<void>> signOut() async {
    _signedIn = false;
    _signedInChanges.add(false);
    return const Ok(null);
  }

  Future<Result<Board>> pair(String code) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!_serviceReachable) {
      return const Err(NetworkFailure('service unreachable'));
    }
    if (code == FakeScenarios.unknownPairingCode) {
      return const Err(NotFoundFailure('unknown code'));
    }
    board
      ..paired = true
      ..lastSeenUtc = _now;
    return Ok(board.toBoard(reachable: _boardOnline));
  }

  Future<Result<WattHours>> energyBetween(DateTime from, DateTime to) =>
      _read(() {
        var wh = 0.0;
        board.hours.forEach((start, h) {
          if (!start.isBefore(from) && start.isBefore(to)) wh += h.wattHours;
        });
        return WattHours(wh.round());
      });

  Future<Result<List<ReadingBucket>>> history(
    DateTime from,
    DateTime to,
    BucketSize size,
  ) => _read(() {
    DateTime keyOf(DateTime h) => switch (size) {
      BucketSize.hour => h,
      BucketSize.day => AppTime.startOfDay(h),
      BucketSize.month => AppTime.startOfMonth(h),
    };
    final grouped = <DateTime, List<FakeHour>>{};
    board.hours.forEach((start, h) {
      if (!start.isBefore(from) && start.isBefore(to)) {
        grouped.putIfAbsent(keyOf(start), () => []).add(h);
      }
    });
    final out = [
      for (final MapEntry(:key, :value) in grouped.entries)
        ReadingBucket(
          startUtc: key,
          energy: WattHours(
            value.fold<double>(0, (s, h) => s + h.wattHours).round(),
          ),
          averagePower: Watts(
            value.fold<double>(0, (s, h) => s + h.wattHours) / value.length,
          ),
          peakPower: Watts(value.map((h) => h.peakW).reduce(max)),
        ),
    ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
    return out;
  });
}

// ------------------------------------------------------------ repositories

final class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<void>> signIn({
    required String email,
    required String password,
  }) => _b.signIn(email, password);

  @override
  Future<Result<void>> signUp({
    required String email,
    required String password,
  }) => _b.signUp(email, password);

  @override
  Future<Result<void>> sendPasswordReset({required String email}) =>
      _b.sendPasswordReset(email);

  @override
  Future<Result<void>> signOut() => _b.signOut();

  @override
  Future<Result<bool>> restoreSession() async => Ok(_b._signedIn);

  @override
  Stream<bool> watchSignedIn() => _b._signedInChanges.stream;

  @override
  Future<Result<String>> currentAccountEmail() => _b._read(() => _b._email);
}

final class FakeBoardRepository implements BoardRepository {
  FakeBoardRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<Board>> pair({required String pairingCode}) =>
      _b.pair(pairingCode);

  @override
  Future<Result<Board?>> getBoard() => _b._read(
    () => _b.board.paired ? _b.board.toBoard(reachable: _b._boardOnline) : null,
  );

  @override
  Future<Result<List<SocketUnit>>> getSockets() =>
      _b._read(() => _b.board.sockets);

  @override
  Future<Result<void>> unpair() => _b._read(() => _b.board.paired = false);
}

final class FakeCommandRepository implements CommandRepository {
  FakeCommandRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<Acknowledged>> execute(
    Command command, {
    required Duration timeout,
  }) => _b.execute(command, timeout: timeout);
}

final class FakeReadingRepository implements ReadingRepository {
  FakeReadingRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<Reading?>> latest() => _b._read(() => _b._latest);

  @override
  Future<Result<WattHours>> energyBetween({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => _b.energyBetween(fromUtc, toUtc);

  @override
  Future<Result<List<ReadingBucket>>> history({
    required DateTime fromUtc,
    required DateTime toUtc,
    required BucketSize size,
  }) => _b.history(fromUtc, toUtc, size);
}

final class FakeEventRepository implements EventRepository {
  FakeEventRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<List<PowerEvent>>> list({
    DateTime? sinceUtc,
    int limit = 100,
  }) => _b._read(() {
    final out =
        _b.board.events.values
            .where((e) => !_b.board.unsynced.contains(e.id))
            .where(
              (e) => sinceUtc == null || !e.outageStartUtc.isBefore(sinceUtc),
            )
            .toList()
          ..sort((a, c) => c.outageStartUtc.compareTo(a.outageStartUtc));
    return out.take(limit).toList();
  });
}

final class FakeScheduleRepository implements ScheduleRepository {
  FakeScheduleRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<List<Schedule>>> list() =>
      _b._read(() => _b.board.schedules.values.toList());

  @override
  Future<Result<List<Countdown>>> countdowns() =>
      _b._read(() => _b.board.countdowns.values.toList());
}

final class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<Tariff?>> getTariff() => _b._read(() => _b.board.tariff);

  @override
  Future<Result<RestorationPolicy>> getPolicy() =>
      _b._read(() => _b.board.policy);
}

final class FakeLiveRepository implements LiveRepository {
  FakeLiveRepository(this._b);
  final FakeBackend _b;

  @override
  Stream<LiveEvent> watch() => _b.watch();
}

/// No-op push for the dev flavour.
final class FakePushRepository implements PushRepository {
  FakePushRepository(this._b);
  final FakeBackend _b;

  @override
  Future<Result<bool?>> permissionDecided() async => Ok(_b._pushAllowed);

  @override
  Future<Result<bool>> requestPermission() async {
    _b._pushAllowed = true;
    return const Ok(true);
  }

  @override
  Future<Result<void>> declinePermission() async {
    _b._pushAllowed = false;
    return const Ok(null);
  }

  @override
  Future<Result<void>> registerDevice() async => const Ok(null);

  @override
  Stream<String> watchOpenedEventIds() => const Stream.empty();
}
