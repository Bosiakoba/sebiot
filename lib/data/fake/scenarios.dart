import 'dart:math';

import '../../core/time_format.dart';
import '../../domain/entities/power_event.dart';
import '../../domain/entities/tariff.dart';
import '../../domain/value_objects/watt_hours.dart';
import 'fake_board.dart';

/// Seed data for the simulator. Every value here is demo data and the app
/// shows the "Demo data" tag while it is in use.
abstract final class FakeScenarios {
  /// Password the fake accepts. Any email works.
  static const demoPassword = 'demo1234';

  /// Pairing code the fake treats as unknown.
  static const unknownPairingCode = 'UNKNOWN0';

  /// Demo tariff (not a real PURC tariff).
  static Tariff demoTariff(DateTime nowUtc) => Tariff.create(
    name: 'Demo tariff',
    setAtUtc: nowUtc.subtract(const Duration(days: 3)),
    blocks: const [
      TariffBlock(upTo: WattHours(300000), rateMicroCedisPerKwh: 1450000),
      TariffBlock(upTo: null, rateMicroCedisPerKwh: 1900000),
    ],
  ).valueOrNull!;

  /// Fills [board] with ~45 days of plausible hourly history up to the
  /// current hour, and a few past outages.
  static void seed(FakeBoard board, DateTime nowUtc, {int seed = 7}) {
    final rnd = Random(seed);
    final thisHour = DateTime.utc(
      nowUtc.year,
      nowUtc.month,
      nowUtc.day,
      nowUtc.hour,
    );
    final first = AppTime.startOfDay(nowUtc.subtract(const Duration(days: 45)));
    for (
      var h = first;
      h.isBefore(thisHour);
      h = h.add(const Duration(hours: 1))
    ) {
      final hour = AppTime.toDisplay(h).hour;
      var wh = 150 * (0.35 + rnd.nextDouble() * 0.15); // fridge duty cycle
      var peak = 150.0;
      if (hour >= 18 && hour <= 22) {
        wh += 60;
        peak += 60;
      }
      if ((hour == 6 || hour == 19) && rnd.nextDouble() < 0.7) {
        wh += 900 * (0.05 + rnd.nextDouble() * 0.08); // kettle
        peak += 900;
      }
      if (hour >= 22 || hour <= 5) {
        wh += 15;
        peak += 15;
      }
      if (rnd.nextDouble() < 0.02) {
        wh = 0; // an outage hour
        peak = 0;
      }
      board.hours[h] = FakeHour(wattHours: wh, peakW: peak);
    }
    board.tariff = demoTariff(nowUtc);
    final day = AppTime.startOfDay(nowUtc);
    final e1 = day
        .subtract(const Duration(days: 1))
        .add(const Duration(hours: 19, minutes: 12, seconds: 40));
    final e2 = day
        .subtract(const Duration(days: 3))
        .add(const Duration(hours: 6, minutes: 2));
    final e3 = day
        .subtract(const Duration(days: 9))
        .add(const Duration(hours: 13, minutes: 41));
    for (final e in [
      PowerEvent(
        id: 'evt_8841',
        outageStartUtc: e1,
        restoredUtc: e1.add(const Duration(hours: 1, minutes: 20, seconds: 25)),
        bufferedOnBoard: true,
        syncedAtUtc: e1.add(const Duration(hours: 1, minutes: 21)),
      ),
      PowerEvent(
        id: 'evt_8790',
        outageStartUtc: e2,
        restoredUtc: e2.add(const Duration(minutes: 12)),
        bufferedOnBoard: false,
        syncedAtUtc: e2,
      ),
      PowerEvent(
        id: 'evt_8655',
        outageStartUtc: e3,
        restoredUtc: e3.add(const Duration(hours: 4, minutes: 5)),
        bufferedOnBoard: false,
        syncedAtUtc: e3,
      ),
    ]) {
      board.events[e.id] = e;
    }
  }
}
