import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/domain/entities/board.dart';
import 'package:sebiot/domain/services/board_status_resolver.dart';

void main() {
  const resolver = BoardStatusResolver(
    staleAfter: Duration(seconds: 30),
    offlineAfter: Duration(minutes: 2),
  );
  final now = DateTime.utc(2026, 12, 4, 12);

  Board board({
    bool reachable = true,
    Duration? age = Duration.zero,
    bool? mains = true,
  }) => Board(
    id: 'brd_01',
    name: 'Board',
    isReachable: reachable,
    lastSeenUtc: age == null ? null : now.subtract(age),
    mainsPresent: mains,
    policy: RestorationPolicy.restorePrevious,
  );

  BoardStatus resolve(Board? b, {bool live = true}) =>
      resolver.resolve(board: b, liveConnected: live, nowUtc: now);

  group('U-05 BoardStatusResolver', () {
    test('U-05 no board is notPaired with unknown mains', () {
      final s = resolve(null);
      expect(s.link, LinkState.notPaired);
      expect(s.mains, MainsState.unknown);
    });

    test('U-05 reachable, connected and fresh is live', () {
      expect(resolve(board()).link, LinkState.live);
    });

    test('U-05 exactly at kStaleAfter is still live', () {
      expect(
        resolve(board(age: const Duration(seconds: 30))).link,
        LinkState.live,
      );
    });

    test('U-05 one second past kStaleAfter is stale', () {
      expect(
        resolve(board(age: const Duration(seconds: 31))).link,
        LinkState.stale,
      );
    });

    test('U-05 exactly at kOfflineAfter is stale; past it is offline', () {
      expect(
        resolve(board(age: const Duration(minutes: 2))).link,
        LinkState.stale,
      );
      expect(
        resolve(board(age: const Duration(minutes: 2, seconds: 1))).link,
        LinkState.offline,
      );
    });

    test('U-05 board not reachable with fresh data is stale', () {
      expect(resolve(board(reachable: false)).link, LinkState.stale);
    });

    test('U-05 null lastSeen is offline', () {
      expect(resolve(board(age: null)).link, LinkState.offline);
    });

    test('U-05 no live connection: service unreachable, at best stale', () {
      final s = resolve(board(), live: false);
      expect(s.serviceReachable, isFalse);
      expect(s.link, LinkState.stale);
    });

    test('U-05 mains maps present, absent and unknown', () {
      expect(resolve(board()).mains, MainsState.present);
      expect(resolve(board(mains: false)).mains, MainsState.absent);
      expect(resolve(board(mains: null)).mains, MainsState.unknown);
    });

    test('U-05 reports the data age', () {
      expect(
        resolve(board(age: const Duration(seconds: 12))).dataAge,
        const Duration(seconds: 12),
      );
    });
  });
}
