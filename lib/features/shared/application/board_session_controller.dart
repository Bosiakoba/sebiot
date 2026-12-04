import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../../domain/entities/board.dart';
import '../../../domain/entities/live_event.dart';
import '../../../domain/entities/power_event.dart';
import '../../../domain/entities/reading.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../../domain/services/board_status_resolver.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../providers.dart';

/// How many recent readings the Dashboard trace keeps.
const kRecentReadings = 40;

/// Everything every screen knows about the board. One source of truth.
final class BoardSessionState {
  const BoardSessionState({
    required this.loading,
    required this.failure,
    required this.board,
    required this.sockets,
    required this.latestReading,
    required this.recentReadings,
    required this.liveConnected,
    required this.status,
    required this.savedAtUtc,
    required this.lastPowerEvent,
  });

  factory BoardSessionState.initial() => const BoardSessionState(
    loading: true,
    failure: null,
    board: null,
    sockets: [],
    latestReading: null,
    recentReadings: [],
    liveConnected: false,
    status: BoardStatus(
      link: LinkState.notPaired,
      mains: MainsState.unknown,
      serviceReachable: false,
      dataAge: null,
    ),
    savedAtUtc: null,
    lastPowerEvent: null,
  );

  /// True until the first snapshot attempt finishes.
  final bool loading;

  /// The last load failure. With data present this means "stale", not error.
  final Failure? failure;

  final Board? board;
  final List<SocketUnit> sockets;
  final Reading? latestReading;
  final List<Reading> recentReadings;
  final bool liveConnected;
  final BoardStatus status;

  /// When the held snapshot was last loaded successfully.
  final DateTime? savedAtUtc;

  /// The newest outage event pushed live.
  final PowerEvent? lastPowerEvent;

  bool get hasData => board != null;

  SocketUnit? socket(SocketNumber n) {
    for (final s in sockets) {
      if (s.number == n) return s;
    }
    return null;
  }

  BoardSessionState copyWith({
    bool? loading,
    Failure? failure,
    bool clearFailure = false,
    Board? board,
    List<SocketUnit>? sockets,
    Reading? latestReading,
    bool clearReading = false,
    List<Reading>? recentReadings,
    bool? liveConnected,
    BoardStatus? status,
    DateTime? savedAtUtc,
    PowerEvent? lastPowerEvent,
  }) => BoardSessionState(
    loading: loading ?? this.loading,
    failure: clearFailure ? null : failure ?? this.failure,
    board: board ?? this.board,
    sockets: sockets ?? this.sockets,
    latestReading: clearReading ? null : latestReading ?? this.latestReading,
    recentReadings: recentReadings ?? this.recentReadings,
    liveConnected: liveConnected ?? this.liveConnected,
    status: status ?? this.status,
    savedAtUtc: savedAtUtc ?? this.savedAtUtc,
    lastPowerEvent: lastPowerEvent ?? this.lastPowerEvent,
  );
}

/// The only subscriber to the live stream. Loads the snapshot, then applies
/// each live event, and recomputes the board status every few seconds.
class BoardSessionController extends Notifier<BoardSessionState> {
  StreamSubscription<LiveEvent>? _sub;
  Timer? _timer;
  final _resolver = const BoardStatusResolver();

  @override
  BoardSessionState build() {
    ref.onDispose(() {
      _sub?.cancel();
      _timer?.cancel();
    });
    _sub = ref.watch(watchLiveEventsProvider).call().listen(_apply);
    _timer = Timer.periodic(kStatusRecomputeEvery, (_) => _recompute());
    Future.microtask(refresh);
    return BoardSessionState.initial();
  }

  BoardStatus _resolve(BoardSessionState s) => _resolver.resolve(
    board: s.board,
    liveConnected: s.liveConnected,
    nowUtc: ref.read(clockProvider).nowUtc(),
  );

  void _set(BoardSessionState s) => state = s.copyWith(status: _resolve(s));

  void _recompute() {
    if (ref.mounted) _set(state);
  }

  /// Reloads the snapshot. On failure with data held, keeps the data and
  /// marks it stale through [BoardSessionState.failure].
  Future<void> refresh() async {
    final r = await ref.read(getBoardSnapshotProvider).call();
    if (!ref.mounted) return;
    switch (r) {
      case Ok(:final value):
        final reading = _newer(state.latestReading, value.latestReading);
        _set(
          state.copyWith(
            loading: false,
            clearFailure: true,
            board: value.board,
            sockets: value.sockets,
            latestReading: reading,
            clearReading: value.board != null && reading == null,
            savedAtUtc: ref.read(clockProvider).nowUtc(),
          ),
        );
      case Err(:final failure):
        _set(state.copyWith(loading: false, failure: failure));
    }
  }

  Reading? _newer(Reading? held, Reading? incoming) {
    if (incoming == null) return held;
    if (held == null) return incoming;
    return incoming.timestampUtc.isBefore(held.timestampUtc) ? held : incoming;
  }

  void _apply(LiveEvent e) {
    if (!ref.mounted) return;
    switch (e) {
      case ReadingReceived(:final reading):
        final held = state.latestReading;
        if (held != null && reading.timestampUtc.isBefore(held.timestampUtc)) {
          return; // older than what we hold
        }
        final board = state.board;
        final seen = board?.lastSeenUtc;
        final recent = [...state.recentReadings, reading];
        _set(
          state.copyWith(
            latestReading: reading,
            recentReadings: recent.length > kRecentReadings
                ? recent.sublist(recent.length - kRecentReadings)
                : recent,
            // A reading proves the board was seen at its timestamp.
            board:
                board != null &&
                    (seen == null || reading.timestampUtc.isAfter(seen))
                ? board.copyWith(lastSeenUtc: reading.timestampUtc)
                : null,
          ),
        );
      case BoardChanged(:final board):
        _set(state.copyWith(board: board));
      case SocketChanged(:final socket):
        // Always accepted, even while that socket is Pending: someone may
        // have pressed the physical button.
        _set(
          state.copyWith(
            sockets: [
              for (final s in state.sockets)
                s.number == socket.number ? socket : s,
            ],
          ),
        );
      case PowerEventReceived(:final event):
        _set(state.copyWith(lastPowerEvent: event));
      case LiveConnectionChanged(:final connected):
        final reconnected = connected && !state.liveConnected;
        _set(state.copyWith(liveConnected: connected));
        if (reconnected && !state.loading) unawaited(refresh());
    }
  }

  /// Applies an acknowledged socket state.
  void confirmSocket(
    SocketNumber n, {
    SwitchState? confirmed,
    String? name,
    required DateTime atUtc,
  }) {
    _set(
      state.copyWith(
        sockets: [
          for (final s in state.sockets)
            s.number == n
                ? s.copyWith(
                    confirmed: confirmed,
                    name: name,
                    lastConfirmedUtc: confirmed == null ? null : atUtc,
                  )
                : s,
        ],
      ),
    );
  }

  /// Applies an acknowledged policy.
  void confirmPolicy(RestorationPolicy policy) {
    final b = state.board;
    if (b != null) _set(state.copyWith(board: b.copyWith(policy: policy)));
  }
}

final boardSessionProvider =
    NotifierProvider<BoardSessionController, BoardSessionState>(
      BoardSessionController.new,
    );

/// True only while the link to the board is live. Commands need it.
final linkLiveProvider = Provider<bool>(
  (ref) => ref.watch(boardSessionProvider.select((s) => s.status.isLive)),
);
