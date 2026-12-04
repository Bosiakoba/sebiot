import '../../core/clock.dart';
import '../../core/result.dart';
import '../../core/time_format.dart';
import '../entities/tariff.dart';
import '../repositories/reading_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/cost_calculator.dart';
import '../value_objects/micro_cedis.dart';
import '../value_objects/watt_hours.dart';

/// Today's whole-board energy and its estimated cost.
final class TodayEnergyAndCost {
  /// Creates the value.
  const TodayEnergyAndCost({
    required this.energy,
    required this.monthToDateBeforeToday,
    required this.tariff,
    required this.cost,
  });

  /// Energy used today.
  final WattHours energy;

  /// Energy used this month before today (block offset).
  final WattHours monthToDateBeforeToday;

  /// The current tariff, or null.
  final Tariff? tariff;

  /// Null when no tariff is set.
  final MicroCedis? cost;

  /// Re-prices [today] with the same tariff and month offset.
  TodayEnergyAndCost withEnergy(WattHours today, CostCalculator calc) =>
      TodayEnergyAndCost(
        energy: today,
        monthToDateBeforeToday: monthToDateBeforeToday,
        tariff: tariff,
        cost: tariff == null
            ? null
            : calc.marginalCost(
                tariff: tariff!,
                monthToDate: monthToDateBeforeToday,
                consumed: today,
              ),
      );
}

/// Loads today's energy and prices it.
final class GetTodayEnergyAndCost {
  /// Creates the use case.
  const GetTodayEnergyAndCost(
    this._readings,
    this._settings,
    this._clock, {
    this.calculator = const CostCalculator(),
  });
  final ReadingRepository _readings;
  final SettingsRepository _settings;
  final Clock _clock;

  /// The calculator.
  final CostCalculator calculator;

  /// Loads and prices.
  Future<Result<TodayEnergyAndCost>> call() async {
    final now = _clock.nowUtc();
    final dayStart = AppTime.startOfDay(now);
    final monthStart = AppTime.startOfMonth(now);
    final today = await _readings.energyBetween(fromUtc: dayStart, toUtc: now);
    if (today case Err(:final failure)) return Err(failure);
    final before = await _readings.energyBetween(
      fromUtc: monthStart,
      toUtc: dayStart,
    );
    if (before case Err(:final failure)) return Err(failure);
    final tariff = await _settings.getTariff();
    if (tariff case Err(:final failure)) return Err(failure);
    return Ok(
      TodayEnergyAndCost(
        energy: WattHours.zero,
        monthToDateBeforeToday: before.valueOrNull!,
        tariff: tariff.valueOrNull,
        cost: null,
      ).withEnergy(today.valueOrNull!, calculator),
    );
  }
}
