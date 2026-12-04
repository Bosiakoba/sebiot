import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/core/number_format.dart';
import 'package:sebiot/domain/entities/tariff.dart';
import 'package:sebiot/domain/services/cost_calculator.dart';
import 'package:sebiot/domain/value_objects/micro_cedis.dart';
import 'package:sebiot/domain/value_objects/watt_hours.dart';

Tariff _tariff(List<TariffBlock> blocks) => Tariff.create(
  name: 'Test',
  setAtUtc: DateTime.utc(2026, 12),
  blocks: blocks,
).valueOrNull!;

void main() {
  const calc = CostCalculator();
  final flat = _tariff(const [
    TariffBlock(upTo: null, rateMicroCedisPerKwh: 1500000),
  ]);
  final blocks = _tariff(const [
    TariffBlock(upTo: WattHours(50000), rateMicroCedisPerKwh: 1000000),
    TariffBlock(upTo: WattHours(300000), rateMicroCedisPerKwh: 1800000),
    TariffBlock(upTo: null, rateMicroCedisPerKwh: 2500000),
  ]);

  group('U-01 CostCalculator', () {
    final cases = <(String, Tariff, int, int, int, String)>[
      ('Flat, ordinary', flat, 0, 12345, 18517500, '18.52'),
      ('Flat, zero use', flat, 0, 0, 0, '0.00'),
      ('Flat, 1 Wh', flat, 0, 1, 1500, '0.00'),
      ('Blocks, inside block 1', blocks, 0, 40000, 40000000, '40.00'),
      (
        'Blocks, crosses the 50,000 limit',
        blocks,
        45000,
        10000,
        14000000,
        '14.00',
      ),
      ('Blocks, exactly at the limit', blocks, 0, 50000, 50000000, '50.00'),
      ('Blocks, one Wh past the limit', blocks, 0, 50001, 50001800, '50.00'),
      (
        'Blocks, crosses two limits',
        blocks,
        40000,
        270000,
        485000000,
        '485.00',
      ),
    ];
    for (final (name, tariff, mtd, used, expected, shown) in cases) {
      test('U-01 $name', () {
        final cost = calc.marginalCost(
          tariff: tariff,
          monthToDate: WattHours(mtd),
          consumed: WattHours(used),
        );
        expect(cost, MicroCedis(expected));
        expect(AppNumbers.cedisFromPesewas(cost.pesewas), shown);
      });
    }

    test('U-01 rounding: a total of 1,499 gives 1 and 1,500 gives 2', () {
      // 1 Wh at 1,499 micro-cedis per kWh is a raw total of 1,499.
      MicroCedis cost(int rate) => calc.marginalCost(
        tariff: _tariff([TariffBlock(upTo: null, rateMicroCedisPerKwh: rate)]),
        monthToDate: WattHours.zero,
        consumed: const WattHours(1),
      );
      expect(cost(1499), const MicroCedis(1));
      expect(cost(1500), const MicroCedis(2));
    });

    test('U-01 splitting a period does not change the month total', () {
      final whole = calc.marginalCost(
        tariff: blocks,
        monthToDate: WattHours.zero,
        consumed: const WattHours(400000),
      );
      var mtd = WattHours.zero;
      var sum = MicroCedis.zero;
      for (final part in [30000, 30000, 140000, 200000]) {
        sum += calc.marginalCost(
          tariff: blocks,
          monthToDate: mtd,
          consumed: WattHours(part),
        );
        mtd += WattHours(part);
      }
      expect(sum, whole);
    });
  });
}
