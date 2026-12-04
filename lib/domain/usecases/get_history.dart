import '../../core/result.dart';
import '../../core/time_format.dart';
import '../entities/reading.dart';
import '../entities/tariff.dart';
import '../repositories/reading_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/cost_calculator.dart';
import '../value_objects/micro_cedis.dart';
import '../value_objects/watt_hours.dart';

/// One chart bucket and its estimated cost.
final class CostedBucket {
  /// Creates the value.
  const CostedBucket({required this.bucket, required this.cost});

  /// The bucket.
  final ReadingBucket bucket;

  /// Null when no tariff is set.
  final MicroCedis? cost;
}

/// History for one range.
final class HistoryResult {
  /// Creates the value.
  const HistoryResult({required this.buckets, required this.tariff});

  /// Buckets oldest first.
  final List<CostedBucket> buckets;

  /// The tariff used for costs, or null.
  final Tariff? tariff;
}

/// Loads history buckets and prices each with the current tariff,
/// carrying the month-to-date offset so block limits are honoured.
final class GetHistory {
  /// Creates the use case.
  const GetHistory(
    this._readings,
    this._settings, {
    this.calculator = const CostCalculator(),
  });
  final ReadingRepository _readings;
  final SettingsRepository _settings;

  /// The calculator.
  final CostCalculator calculator;

  /// Loads [fromUtc, toUtc) in [size] buckets.
  Future<Result<HistoryResult>> call({
    required DateTime fromUtc,
    required DateTime toUtc,
    required BucketSize size,
  }) async {
    final history = await _readings.history(
      fromUtc: fromUtc,
      toUtc: toUtc,
      size: size,
    );
    if (history case Err(:final failure)) return Err(failure);
    final tariffResult = await _settings.getTariff();
    if (tariffResult case Err(:final failure)) return Err(failure);
    final tariff = tariffResult.valueOrNull;
    final buckets = [...history.valueOrNull!]
      ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
    if (tariff == null || buckets.isEmpty) {
      return Ok(
        HistoryResult(
          buckets: [
            for (final b in buckets) CostedBucket(bucket: b, cost: null),
          ],
          tariff: tariff,
        ),
      );
    }
    final firstMonth = AppTime.startOfMonth(buckets.first.startUtc);
    final offset = await _readings.energyBetween(
      fromUtc: firstMonth,
      toUtc: buckets.first.startUtc,
    );
    if (offset case Err(:final failure)) return Err(failure);
    var monthToDate = offset.valueOrNull!;
    var month = firstMonth;
    final out = <CostedBucket>[];
    for (final b in buckets) {
      final m = AppTime.startOfMonth(b.startUtc);
      if (m != month) {
        month = m;
        monthToDate = WattHours.zero; // block limits restart each month
      }
      out.add(
        CostedBucket(
          bucket: b,
          cost: calculator.marginalCost(
            tariff: tariff,
            monthToDate: monthToDate,
            consumed: b.energy,
          ),
        ),
      );
      monthToDate = monthToDate + b.energy;
    }
    return Ok(HistoryResult(buckets: out, tariff: tariff));
  }
}
