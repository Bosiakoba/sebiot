import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/domain/value_objects/micro_cedis.dart';
import 'package:sebiot/domain/value_objects/socket_number.dart';
import 'package:sebiot/domain/value_objects/watt_hours.dart';

void main() {
  group('U-04 WattHours.consumed', () {
    test('U-04 normal step', () {
      expect(
        WattHours.consumed(
          from: const WattHours(1000),
          to: const WattHours(1250),
        ),
        const WattHours(250),
      );
    });
    test('U-04 zero', () {
      expect(
        WattHours.consumed(
          from: const WattHours(500),
          to: const WattHours(500),
        ),
        WattHours.zero,
      );
    });
    test('U-04 counter reset: from 5,000 to 120 gives 120', () {
      expect(
        WattHours.consumed(
          from: const WattHours(5000),
          to: const WattHours(120),
        ),
        const WattHours(120),
      );
    });
  });

  group('U-15 value objects', () {
    test('U-15 SocketNumber accepts only 1 to 4', () {
      expect(SocketNumber.tryFrom(0), isNull);
      expect(SocketNumber.tryFrom(5), isNull);
      expect(SocketNumber.tryFrom(-1), isNull);
      expect(SocketNumber.tryFrom(1), SocketNumber.one);
      expect(SocketNumber.tryFrom(4), SocketNumber.four);
      expect(SocketNumber.all.map((s) => s.value), [1, 2, 3, 4]);
    });
    test('U-15 negative energy and money are rejected', () {
      expect(() => WattHours(-1), throwsA(isA<AssertionError>()));
      expect(() => MicroCedis(-1), throwsA(isA<AssertionError>()));
    });
    test('U-15 pesewas round half up', () {
      expect(const MicroCedis(4999).pesewas, 0);
      expect(const MicroCedis(5000).pesewas, 1);
      expect(const MicroCedis(18517500).pesewas, 1852);
    });
  });
}
