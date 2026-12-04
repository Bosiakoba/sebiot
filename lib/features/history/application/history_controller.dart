import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/tariff.dart';
import '../../../domain/repositories/reading_repository.dart';
import '../../../domain/usecases/get_history.dart';
import '../../../domain/value_objects/micro_cedis.dart';
import '../../../domain/value_objects/watt_hours.dart';
import '../../../domain/value_objects/watts.dart';
import '../../shared/providers.dart';

enum HistoryRange { day, week, month }

enum HistoryMetric { energy, cost }

/// One bar slot. Null energy means no data for that period.
final class HistorySlot {
  const HistorySlot({
    required this.startUtc,
    required this.energy,
    required this.cost,
    required this.peak,
  });
  final DateTime startUtc;
  final WattHours? energy;
  final MicroCedis? cost;
  final Watts? peak;
}

/// A range ready to chart, with its summary.
final class HistorySeries {
  const HistorySeries({
    required this.range,
    required this.slots,
    required this.tariff,
    required this.totalEnergy,
    required this.totalCost,
    required this.peak,
  });
  final HistoryRange range;
  final List<HistorySlot> slots;
  final Tariff? tariff;
  final WattHours totalEnergy;

  /// Null when no tariff is set.
  final MicroCedis? totalCost;
  final Watts? peak;

  bool get isEmpty => slots.every((s) => s.energy == null);
}

/// The window and bucket size for a range, in UTC.
(DateTime, DateTime, BucketSize, int) windowFor(HistoryRange r, DateTime now) {
  final today = AppTime.startOfDay(now);
  return switch (r) {
    HistoryRange.day => (
      today,
      today.add(const Duration(days: 1)),
      BucketSize.hour,
      24,
    ),
    HistoryRange.week => (
      today.subtract(const Duration(days: 6)),
      today.add(const Duration(days: 1)),
      BucketSize.day,
      7,
    ),
    HistoryRange.month => () {
      final start = AppTime.startOfMonth(now);
      final d = AppTime.toDisplay(start);
      final next = AppTime.fromDisplay(DateTime.utc(d.year, d.month + 1));
      return (start, next, BucketSize.day, next.difference(start).inDays);
    }(),
  };
}

/// Lays costed buckets into fixed slots and sums the range. Pure.
HistorySeries buildSeries(
  HistoryRange range,
  DateTime now,
  HistoryResult result,
) {
  final (from, _, size, count) = windowFor(range, now);
  final step = size == BucketSize.hour
      ? const Duration(hours: 1)
      : const Duration(days: 1);
  final byStart = {for (final b in result.buckets) b.bucket.startUtc: b};
  var total = WattHours.zero;
  var cost = MicroCedis.zero;
  Watts? peak;
  final slots = <HistorySlot>[];
  for (var i = 0; i < count; i++) {
    final start = from.add(step * i);
    final b = byStart[start];
    if (b != null) {
      total += b.bucket.energy;
      if (b.cost != null) cost += b.cost!;
      if (peak == null || b.bucket.peakPower.value > peak.value) {
        peak = b.bucket.peakPower;
      }
    }
    slots.add(
      HistorySlot(
        startUtc: start,
        energy: b?.bucket.energy,
        cost: b?.cost,
        peak: b?.bucket.peakPower,
      ),
    );
  }
  return HistorySeries(
    range: range,
    slots: slots,
    tariff: result.tariff,
    totalEnergy: total,
    totalCost: result.tariff == null ? null : cost,
    peak: peak,
  );
}

final historyDataProvider = FutureProvider.family<HistorySeries, HistoryRange>((
  ref,
  range,
) async {
  final now = ref.read(clockProvider).nowUtc();
  final (from, to, size, _) = windowFor(range, now);
  final r = await ref
      .read(getHistoryProvider)
      .call(fromUtc: from, toUtc: to, size: size);
  return switch (r) {
    Ok(:final value) => buildSeries(range, now, value),
    Err(:final failure) => throw failure,
  };
});

/// The selected range and metric.
final class HistorySelection {
  const HistorySelection(this.range, this.metric);
  final HistoryRange range;
  final HistoryMetric metric;
}

class HistoryController extends Notifier<HistorySelection> {
  @override
  HistorySelection build() =>
      const HistorySelection(HistoryRange.day, HistoryMetric.energy);

  void setRange(HistoryRange r) => state = HistorySelection(r, state.metric);
  void setMetric(HistoryMetric m) => state = HistorySelection(state.range, m);
}

final historyControllerProvider =
    NotifierProvider<HistoryController, HistorySelection>(
      HistoryController.new,
    );
