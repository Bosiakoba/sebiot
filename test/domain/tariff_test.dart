import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/core/failure.dart';
import 'package:sebiot/core/result.dart';
import 'package:sebiot/domain/entities/tariff.dart';
import 'package:sebiot/domain/value_objects/watt_hours.dart';

Result<Tariff> _create(List<TariffBlock> blocks, {String name = 'Home'}) =>
    Tariff.create(name: name, setAtUtc: DateTime.utc(2026), blocks: blocks);

String? _issue(Result<Tariff> r) =>
    r.failureOrNull is ValidationFailure ? r.failureOrNull!.message : null;

void main() {
  group('U-03 Tariff.create', () {
    test('U-03 accepts a single rate and valid blocks', () {
      expect(
        _create(const [TariffBlock(upTo: null, rateMicroCedisPerKwh: 0)]),
        isA<Ok<Tariff>>(),
      );
      expect(
        _create(const [
          TariffBlock(upTo: WattHours(50000), rateMicroCedisPerKwh: 1),
          TariffBlock(upTo: null, rateMicroCedisPerKwh: 2),
        ]),
        isA<Ok<Tariff>>(),
      );
    });

    test('U-03 rejects no blocks', () {
      expect(_issue(_create(const [])), TariffIssue.blockCount.name);
    });

    test('U-03 rejects non-increasing limits', () {
      final r = _create(const [
        TariffBlock(upTo: WattHours(5000), rateMicroCedisPerKwh: 1),
        TariffBlock(upTo: WattHours(5000), rateMicroCedisPerKwh: 1),
        TariffBlock(upTo: null, rateMicroCedisPerKwh: 1),
      ]);
      expect(_issue(r), TariffIssue.limitsNotIncreasing.name);
    });

    test('U-03 rejects a null limit that is not last', () {
      final r = _create(const [
        TariffBlock(upTo: null, rateMicroCedisPerKwh: 1),
        TariffBlock(upTo: WattHours(5000), rateMicroCedisPerKwh: 1),
      ]);
      expect(_issue(r), TariffIssue.unboundedPlacement.name);
    });

    test('U-03 rejects a negative rate', () {
      final r = _create(const [
        TariffBlock(upTo: null, rateMicroCedisPerKwh: -1),
      ]);
      expect(_issue(r), TariffIssue.negativeRate.name);
    });

    test('U-03 rejects a bad name, and trims a good one', () {
      const one = [TariffBlock(upTo: null, rateMicroCedisPerKwh: 1)];
      expect(_issue(_create(one, name: '   ')), TariffIssue.name.name);
      expect(_issue(_create(one, name: 'x' * 41)), TariffIssue.name.name);
      expect(_create(one, name: '  Home ').valueOrNull!.name, 'Home');
    });

    test('U-03 rejects more than six blocks', () {
      final r = _create([
        for (var i = 1; i <= 6; i++)
          TariffBlock(upTo: WattHours(i * 1000), rateMicroCedisPerKwh: 1),
        const TariffBlock(upTo: null, rateMicroCedisPerKwh: 1),
      ]);
      expect(_issue(r), TariffIssue.blockCount.name);
    });
  });
}
