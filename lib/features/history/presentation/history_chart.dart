import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/number_format.dart';
import '../../../core/time_format.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/history_controller.dart';

/// Bar chart of energy or cost per slot. Values are converted to doubles
/// only to size the bars; every label comes from the integer formatters.
class HistoryChart extends StatelessWidget {
  const HistoryChart({super.key, required this.series, required this.metric});

  final HistorySeries series;
  final HistoryMetric metric;

  double? _value(HistorySlot s) => switch (metric) {
    HistoryMetric.energy => s.energy == null ? null : s.energy!.value / 1000,
    HistoryMetric.cost => s.cost == null ? null : s.cost!.pesewas / 100,
  };

  String _valueText(HistorySlot s) => switch (metric) {
    HistoryMetric.energy =>
      '${AppNumbers.kwhFromWattHours(s.energy?.value ?? 0)} ${CommonStrings.unitKwh}',
    HistoryMetric.cost => CommonStrings.money(
      AppNumbers.cedisFromPesewas(s.cost?.pesewas ?? 0),
    ),
  };

  String _period(HistorySlot s) => switch (series.range) {
    HistoryRange.day =>
      '${AppTime.time(s.startUtc)}–${AppTime.time(s.startUtc.add(const Duration(hours: 1)))}',
    HistoryRange.week => AppTime.weekdayDate(s.startUtc),
    HistoryRange.month => AppTime.dayMonth(s.startUtc),
  };

  String? _axisLabel(int i) {
    final s = series.slots[i];
    return switch (series.range) {
      HistoryRange.day => i % 6 == 0 ? AppTime.time(s.startUtc) : null,
      HistoryRange.week => AppTime.weekdayShort(s.startUtc),
      HistoryRange.month =>
        i % 7 == 0 ? AppTime.toDisplay(s.startUtc).day.toString() : null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final values = [for (final s in series.slots) _value(s) ?? 0];
    final top = values.fold<double>(0, (a, b) => a > b ? a : b);
    final maxY = top <= 0 ? 1.0 : top * 1.2;
    final barWidth = switch (series.range) {
      HistoryRange.day => Space.sm - Space.xxs,
      HistoryRange.week => Space.lg,
      HistoryRange.month => Space.sm - Space.xxs,
    };
    final labelStyle = context.text.labelSmall?.copyWith(
      color: c.onSurfaceVariant,
    );
    return Semantics(
      label: HistoryStrings.chartSemantics,
      child: SizedBox(
        height: Sizes.chartHeight,
        child: BarChart(
          duration: context.reduceMotion ? Duration.zero : Motion.settle,
          curve: Curves.easeOutCubic,
          BarChartData(
            maxY: maxY,
            minY: 0,
            alignment: BarChartAlignment.spaceBetween,
            borderData: FlBorderData(
              show: true,
              border: Border(bottom: BorderSide(color: c.outlineVariant)),
            ),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: maxY / 4,
              getDrawingHorizontalLine: (_) => FlLine(
                color: c.outlineVariant.withValues(alpha: Emphasis.disabled),
                strokeWidth: Sizes.hairline,
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: Space.lg,
                  getTitlesWidget: (v, meta) {
                    final label = _axisLabel(v.toInt());
                    return SideTitleWidget(
                      meta: meta,
                      child: label == null
                          ? const SizedBox.shrink()
                          : Text(label, style: labelStyle),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => c.inverseSurface,
                tooltipBorderRadius: BorderRadius.circular(Radii.badge),
                getTooltipItem: (group, _, _, _) {
                  final s = series.slots[group.x];
                  if (_value(s) == null) return null;
                  return BarTooltipItem(
                    '${_period(s)}\n${_valueText(s)}',
                    context.text.labelMedium!.copyWith(
                      color: c.onInverseSurface,
                    ),
                  );
                },
              ),
            ),
            barGroups: [
              for (var i = 0; i < series.slots.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: values[i],
                      width: barWidth,
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          c.primary.withValues(alpha: Emphasis.rim),
                          c.primary,
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(Sizes.chartBarRadius),
                      ),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: c.surfaceContainer,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
