import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/app/router.dart';
import 'package:sebiot/domain/entities/reading.dart';
import 'package:sebiot/domain/entities/tariff.dart';
import 'package:sebiot/domain/usecases/get_today_energy_and_cost.dart';
import 'package:sebiot/domain/value_objects/amps.dart';
import 'package:sebiot/domain/value_objects/micro_cedis.dart';
import 'package:sebiot/domain/value_objects/volts.dart';
import 'package:sebiot/domain/value_objects/watt_hours.dart';
import 'package:sebiot/domain/value_objects/watts.dart';
import 'package:sebiot/features/dashboard/application/dashboard_controller.dart';
import 'package:sebiot/features/shared/application/board_session_controller.dart';
import 'package:sebiot/features/shared/application/session_controller.dart';

Reading _reading(int totalWh) => Reading(
  timestampUtc: DateTime.utc(2026, 12, 4, 12),
  vrms: const Volts(230),
  irms: const Amps(1),
  activePower: const Watts(200),
  totalEnergy: WattHours(totalWh),
);

void main() {
  group('A-04 redirect', () {
    const s = SessionStatus.values;
    test('A-04 every session state resolves to the right route', () {
      expect(redirectFor(s[0], Routes.dashboard), Routes.splash);
      expect(redirectFor(s[0], Routes.splash), isNull);
      expect(redirectFor(s[1], Routes.dashboard), Routes.signIn);
      expect(redirectFor(s[1], Routes.signIn), isNull);
      expect(redirectFor(s[2], Routes.dashboard), Routes.pair);
      expect(redirectFor(s[2], Routes.pair), isNull);
      expect(redirectFor(s[2], Routes.wifi), isNull);
      expect(redirectFor(s[3], Routes.splash), Routes.dashboard);
      expect(redirectFor(s[3], Routes.signIn), Routes.dashboard);
      expect(redirectFor(s[3], Routes.pair), Routes.dashboard);
      expect(redirectFor(s[3], Routes.history), isNull);
      expect(redirectFor(s[3], Routes.tariff), isNull);
    });
  });

  group('A-03 dashboard view', () {
    final tariff = Tariff.create(
      name: 'Flat',
      setAtUtc: DateTime.utc(2026, 12),
      blocks: const [TariffBlock(upTo: null, rateMicroCedisPerKwh: 1500000)],
    ).valueOrNull!;

    BoardSessionState session(int meter) =>
        BoardSessionState.initial().copyWith(latestReading: _reading(meter));

    test('A-03 cost is null when no tariff is set', () {
      const today = AsyncData(
        TodayBaseline(
          TodayEnergyAndCost(
            energy: WattHours(1000),
            monthToDateBeforeToday: WattHours.zero,
            tariff: null,
            cost: null,
          ),
          WattHours(5000),
        ),
      );
      final v = buildDashboardView(session(5500), today);
      expect(v.todayCost, isNull);
      expect(v.tariff, isNull);
      expect(v.todayEnergy, const WattHours(1500));
    });

    test('A-03 live readings extend today and re-price it', () {
      final today = AsyncData(
        TodayBaseline(
          TodayEnergyAndCost(
            energy: const WattHours(12000),
            monthToDateBeforeToday: WattHours.zero,
            tariff: tariff,
            cost: const MicroCedis(18000000),
          ),
          const WattHours(100000),
        ),
      );
      final v = buildDashboardView(session(100345), today);
      expect(v.todayEnergy, const WattHours(12345));
      expect(v.todayCost, const MicroCedis(18517500)); // GH₵ 18.52
    });

    test('A-03 a meter reset counts the new value only', () {
      final today = AsyncData(
        TodayBaseline(
          TodayEnergyAndCost(
            energy: const WattHours(1000),
            monthToDateBeforeToday: WattHours.zero,
            tariff: tariff,
            cost: null,
          ),
          const WattHours(5000),
        ),
      );
      expect(
        buildDashboardView(session(120), today).todayEnergy,
        const WattHours(1120),
      );
    });
  });
}
