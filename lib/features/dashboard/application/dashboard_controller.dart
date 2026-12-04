import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../../domain/entities/reading.dart';
import '../../../domain/entities/tariff.dart';
import '../../../domain/services/cost_calculator.dart';
import '../../../domain/usecases/get_today_energy_and_cost.dart';
import '../../../domain/value_objects/micro_cedis.dart';
import '../../../domain/value_objects/watt_hours.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/providers.dart';

/// Today's energy as loaded, plus the meter count at load time so live
/// readings can extend it without another request.
final class TodayBaseline {
  const TodayBaseline(this.loaded, this.meterAtLoad);
  final TodayEnergyAndCost loaded;
  final WattHours? meterAtLoad;
}

/// Loads today's energy and cost once; pull-to-refresh reloads it.
class TodayController extends AsyncNotifier<TodayBaseline> {
  @override
  Future<TodayBaseline> build() async {
    final meter = ref.read(boardSessionProvider).latestReading?.totalEnergy;
    final r = await ref.read(getTodayEnergyAndCostProvider).call();
    return switch (r) {
      Ok(:final value) => TodayBaseline(value, meter),
      Err(:final failure) => throw failure,
    };
  }
}

final todayProvider = AsyncNotifierProvider<TodayController, TodayBaseline>(
  TodayController.new,
);

/// What the Dashboard shows. All readings are whole-board values.
final class DashboardView {
  const DashboardView({
    required this.session,
    required this.todayEnergy,
    required this.todayCost,
    required this.tariff,
    required this.todayLoading,
  });

  final BoardSessionState session;

  /// Null until loaded.
  final WattHours? todayEnergy;

  /// Null when no tariff is set (the screen shows "Set your tariff").
  final MicroCedis? todayCost;
  final Tariff? tariff;
  final bool todayLoading;

  Reading? get reading => session.latestReading;
}

/// Today's energy = loaded figure + what the meter counted since.
DashboardView buildDashboardView(
  BoardSessionState session,
  AsyncValue<TodayBaseline> today, {
  CostCalculator calculator = const CostCalculator(),
}) {
  final base = today.value;
  if (base == null) {
    return DashboardView(
      session: session,
      todayEnergy: null,
      todayCost: null,
      tariff: null,
      todayLoading: today.isLoading,
    );
  }
  final meterNow = session.latestReading?.totalEnergy;
  final since = base.meterAtLoad == null || meterNow == null
      ? WattHours.zero
      : WattHours.consumed(from: base.meterAtLoad!, to: meterNow);
  final current = base.loaded.withEnergy(
    base.loaded.energy + since,
    calculator,
  );
  return DashboardView(
    session: session,
    todayEnergy: current.energy,
    todayCost: current.cost,
    tariff: current.tariff,
    todayLoading: false,
  );
}

final dashboardProvider = Provider<DashboardView>(
  (ref) => buildDashboardView(
    ref.watch(boardSessionProvider),
    ref.watch(todayProvider),
  ),
);
