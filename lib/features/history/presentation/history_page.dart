import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/failure.dart';
import '../../../core/number_format.dart';
import '../../../core/time_format.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/presentation/widgets/age_label.dart';
import '../../shared/presentation/widgets/board_header.dart';
import '../../shared/presentation/widgets/empty_view.dart';
import '../../shared/presentation/widgets/error_view.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/reading_tile.dart';
import '../../shared/presentation/widgets/section_header.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/history_controller.dart';
import 'history_chart.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sel = ref.watch(historyControllerProvider);
    final ctl = ref.read(historyControllerProvider.notifier);
    final data = ref.watch(historyDataProvider(sel.range));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BoardHeader(title: HistoryStrings.title),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () =>
                    ref.refresh(historyDataProvider(sel.range).future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.md,
                    Space.md,
                    Space.md,
                    Space.xl,
                  ),
                  children: [
                    const FadeSlideIn(order: 0, child: _LatestReadingCard()),
                    const SizedBox(height: Space.md),
                    FadeSlideIn(
                      order: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<HistoryRange>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: HistoryRange.day,
                                label: Text(HistoryStrings.day),
                              ),
                              ButtonSegment(
                                value: HistoryRange.week,
                                label: Text(HistoryStrings.week),
                              ),
                              ButtonSegment(
                                value: HistoryRange.month,
                                label: Text(HistoryStrings.month),
                              ),
                            ],
                            selected: {sel.range},
                            onSelectionChanged: (s) => ctl.setRange(s.first),
                          ),
                          const SizedBox(height: Space.sm),
                          SegmentedButton<HistoryMetric>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: HistoryMetric.energy,
                                icon: Icon(Icons.bolt_outlined),
                                label: Text(HistoryStrings.energy),
                              ),
                              ButtonSegment(
                                value: HistoryMetric.cost,
                                icon: Icon(Icons.payments_outlined),
                                label: Text(HistoryStrings.cost),
                              ),
                            ],
                            selected: {sel.metric},
                            onSelectionChanged: (s) => ctl.setMetric(s.first),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.md),
                    switch (data) {
                      AsyncData(:final value) => FadeSlideIn(
                        order: 2,
                        child: _SeriesView(series: value, metric: sel.metric),
                      ),
                      AsyncError(:final error) => ErrorView(
                        failure: error is Failure
                            ? error
                            : UnknownFailure(error.toString()),
                        onRetry: () =>
                            ref.invalidate(historyDataProvider(sel.range)),
                      ),
                      _ => const SizedBox(
                        height: Sizes.chartHeight,
                        child: LoadingView(),
                      ),
                    },
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestReadingCard extends ConsumerWidget {
  const _LatestReadingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(boardSessionProvider);
    final r = s.latestReading;
    final live = s.status.isLive;
    final tactile = context.tactile;
    String v(String Function() f) => r == null ? CommonStrings.noValue : f();
    final volts = v(() => AppNumbers.volts(r!.vrms.value));
    final amps = v(() => AppNumbers.amps(r!.irms.value));
    final watts = v(() => AppNumbers.watts(r!.activePower.value));
    final kwh = v(() => AppNumbers.kwhFromWattHours(r!.totalEnergy.value));

    Widget cell(
      IconData icon,
      String label,
      String value,
      String unit,
      String spoken,
    ) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.smd,
          vertical: Space.sm,
        ),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(Radii.control),
          border: Border.all(
            color: context.colors.outlineVariant,
            width: Sizes.hairline,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: Space.xxs),
              child: Icon(
                icon,
                size: Sizes.iconXs,
                color: live
                    ? context.colors.primary
                    : context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: Space.xs),
            Expanded(
              child: ReadingTile(
                label: label,
                value: value,
                unit: unit,
                semanticsLabel: '$label, $value $spoken',
              ),
            ),
          ],
        ),
      ),
    );

    return InstrumentCard(
      padding: EdgeInsets.zero,
      highlighted: live && r != null,
      glowColor: tactile.glowActive,
      child: Container(
        decoration: BoxDecoration(
          gradient: live && r != null
              ? RadialGradient(
                  center: const Alignment(0, -1.1),
                  radius: 1.25,
                  colors: [
                    tactile.glowActive.withValues(alpha: Emphasis.faint * 2),
                    tactile.glowActive.withValues(alpha: 0),
                  ],
                )
              : null,
        ),
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    HistoryStrings.latestReading,
                    style: context.text.titleSmall,
                  ),
                ),
                Text(
                  CommonStrings.wholeBoard,
                  style: context.text.labelSmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cell(
                    Icons.bolt_rounded,
                    HistoryStrings.voltage,
                    volts,
                    CommonStrings.unitV,
                    'volts',
                  ),
                  const SizedBox(width: Space.sm),
                  cell(
                    Icons.waves_rounded,
                    HistoryStrings.current,
                    amps,
                    CommonStrings.unitA,
                    'amps',
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.sm),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cell(
                    Icons.speed_rounded,
                    HistoryStrings.power,
                    watts,
                    CommonStrings.unitW,
                    'watts',
                  ),
                  const SizedBox(width: Space.sm),
                  cell(
                    Icons.data_usage_rounded,
                    HistoryStrings.totalEnergyMeter,
                    kwh,
                    CommonStrings.unitKwh,
                    'kilowatt hours',
                  ),
                ],
              ),
            ),
            if (r != null) ...[
              const SizedBox(height: Space.md),
              AgeLabel(atUtc: r.timestampUtc, live: live),
            ],
          ],
        ),
      ),
    );
  }
}

class _SeriesView extends StatelessWidget {
  const _SeriesView({required this.series, required this.metric});
  final HistorySeries series;
  final HistoryMetric metric;

  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) {
      return const InstrumentCard(
        child: EmptyView(
          icon: Icons.insert_chart_outlined_rounded,
          title: HistoryStrings.emptyTitle,
          body: HistoryStrings.emptyBody,
        ),
      );
    }
    final tariff = series.tariff;
    if (metric == HistoryMetric.cost && tariff == null) {
      return InstrumentCard(
        child: EmptyView(
          icon: Icons.payments_outlined,
          title: HistoryStrings.noTariff,
          actionLabel: HistoryStrings.setTariff,
          onAction: () => context.push(Routes.tariff),
        ),
      );
    }
    final cost = series.totalCost;
    final peak = series.peak;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InstrumentCard(
          padding: const EdgeInsets.fromLTRB(
            Space.sm,
            Space.lg,
            Space.sm,
            Space.sm,
          ),
          child: HistoryChart(series: series, metric: metric),
        ),
        const SectionHeader(HistoryStrings.title),
        InstrumentCard(
          child: Wrap(
            spacing: Space.lg,
            runSpacing: Space.md,
            children: [
              ReadingTile(
                label: HistoryStrings.totalEnergy,
                value: AppNumbers.kwhFromWattHours(series.totalEnergy.value),
                unit: CommonStrings.unitKwh,
                semanticsLabel:
                    '${HistoryStrings.totalEnergy}, '
                    '${AppNumbers.kwhFromWattHours(series.totalEnergy.value)} '
                    'kilowatt hours',
              ),
              if (cost != null)
                ReadingTile(
                  label: HistoryStrings.estimatedCost,
                  value: AppNumbers.cedisFromPesewas(cost.pesewas),
                  unit: CommonStrings.currency,
                  unitFirst: true,
                  semanticsLabel:
                      '${HistoryStrings.estimatedCost}, '
                      '${AppNumbers.cedisFromPesewas(cost.pesewas)} cedis',
                ),
              if (peak != null)
                ReadingTile(
                  label: HistoryStrings.peakPower,
                  value: AppNumbers.watts(peak.value),
                  unit: CommonStrings.unitW,
                  semanticsLabel:
                      '${HistoryStrings.peakPower}, '
                      '${AppNumbers.watts(peak.value)} watts',
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.smd),
        InstrumentCard(
          onTap: () => context.push(Routes.tariff),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.smd,
          ),
          child: Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: Sizes.iconMd,
                color: context.colors.primary,
              ),
              const SizedBox(width: Space.smd),
              Expanded(
                child: Text(
                  tariff != null
                      ? HistoryStrings.noteWithTariff(
                          SettingsStrings.tariffSummary(
                            tariff.name,
                            AppTime.date(tariff.setAtUtc),
                          ),
                        )
                      : HistoryStrings.note,
                  style: context.text.bodySmall,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: Sizes.iconMd,
                color: context.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
