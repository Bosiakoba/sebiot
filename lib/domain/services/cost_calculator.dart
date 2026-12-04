import '../entities/tariff.dart';
import '../value_objects/micro_cedis.dart';
import '../value_objects/watt_hours.dart';

/// Prices energy against a block tariff. Block limits apply within one
/// calendar month, so the cost of a period depends on what was already used
/// earlier that month. Integer arithmetic only.
final class CostCalculator {
  /// Creates the calculator.
  const CostCalculator();

  /// Cost of [consumed] when [monthToDate] has already been used this month.
  MicroCedis marginalCost({
    required Tariff tariff,
    required WattHours monthToDate,
    required WattHours consumed,
  }) {
    final start = monthToDate.value;
    final end = start + consumed.value;
    var total = 0; // Wh × micro-cedis per kWh, i.e. 1000 × micro-cedis
    var blockStart = 0;
    for (final block in tariff.blocks) {
      final blockEnd = block.upTo?.value;
      final upper = blockEnd == null || end < blockEnd ? end : blockEnd;
      final lower = start > blockStart ? start : blockStart;
      final overlap = upper - lower;
      if (overlap > 0) total += overlap * block.rateMicroCedisPerKwh;
      if (blockEnd == null || blockEnd >= end) break;
      blockStart = blockEnd;
    }
    return MicroCedis((total + 500) ~/ 1000);
  }
}
