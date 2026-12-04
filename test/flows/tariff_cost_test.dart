import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/app/bootstrap.dart';
import 'package:sebiot/data/fake/fake_backend.dart';
import 'package:sebiot/domain/entities/tariff.dart';
import 'package:sebiot/domain/services/cost_calculator.dart';
import 'package:sebiot/features/dashboard/application/dashboard_controller.dart';
import 'package:sebiot/features/settings/application/settings_controller.dart';
import 'package:sebiot/features/shared/application/board_session_controller.dart';

void main() {
  test('I-07 saving a tariff changes the cost shown', () async {
    final backend = FakeBackend(
      signedIn: true,
      paired: true,
      latency: Duration.zero,
      ackDelay: const Duration(milliseconds: 10),
    );
    final c = ProviderContainer(overrides: devOverrides(backend));
    addTearDown(() {
      c.dispose();
      backend.dispose();
    });
    c.listen(boardSessionProvider, (_, _) {});
    c.listen(dashboardProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c.read(linkLiveProvider), isTrue);

    final before = await c.read(todayProvider.future);
    expect(before.loaded.cost, isNotNull);

    c.listen(settingsProvider, (_, _) {});
    await c.read(settingsProvider.future);
    const blocks = [TariffBlock(upTo: null, rateMicroCedisPerKwh: 3000000)];
    final r = await c
        .read(settingsProvider.notifier)
        .saveTariff('Doubled', blocks);
    expect(r!.failureOrNull, isNull);

    final after = await c.read(todayProvider.future);
    expect(after.loaded.tariff!.name, 'Doubled');
    final expected = const CostCalculator().marginalCost(
      tariff: after.loaded.tariff!,
      monthToDate: after.loaded.monthToDateBeforeToday,
      consumed: after.loaded.energy,
    );
    expect(after.loaded.cost, expected);
    expect(after.loaded.cost, isNot(before.loaded.cost));
  });
}
