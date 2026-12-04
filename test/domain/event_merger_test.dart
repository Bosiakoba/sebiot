import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/domain/entities/power_event.dart';
import 'package:sebiot/domain/services/event_merger.dart';

PowerEvent _e(String id, int day, {int? restoredDay, bool buffered = false}) =>
    PowerEvent(
      id: id,
      outageStartUtc: DateTime.utc(2026, 12, day),
      restoredUtc: restoredDay == null
          ? null
          : DateTime.utc(2026, 12, restoredDay, 1),
      bufferedOnBoard: buffered,
      syncedAtUtc: null,
    );

void main() {
  const merger = EventMerger();

  group('U-06 EventMerger', () {
    test('U-06 incoming replaces cached by id (ongoing becomes finished)', () {
      final out = merger.merge([_e('a', 1)], [_e('a', 1, restoredDay: 1)]);
      expect(out, hasLength(1));
      expect(out.single.isOngoing, isFalse);
    });

    test('U-06 sorts newest first', () {
      final out = merger.merge([_e('a', 1), _e('c', 3)], [_e('b', 2)]);
      expect(out.map((e) => e.id), ['c', 'b', 'a']);
    });

    test('U-06 applies the limit, keeping the newest', () {
      final out = merger.merge(
        [for (var d = 1; d <= 10; d++) _e('e$d', d)],
        const [],
        limit: 3,
      );
      expect(out.map((e) => e.id), ['e10', 'e9', 'e8']);
    });

    test('U-06 is idempotent', () {
      final cached = [_e('a', 1), _e('b', 2)];
      final incoming = [_e('b', 2, restoredDay: 2, buffered: true), _e('c', 3)];
      final once = merger.merge(cached, incoming);
      final twice = merger.merge(once, incoming);
      expect(twice, once);
    });

    test('U-06 never merges different ids with the same time', () {
      final out = merger.merge([_e('a', 1)], [_e('b', 1)]);
      expect(out, hasLength(2));
    });
  });
}
