import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/number_format.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../../domain/services/board_status_resolver.dart';
import '../../pairing/presentation/board_setup_view.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/application/session_controller.dart';
import '../../shared/presentation/widgets/age_label.dart';
import '../../shared/presentation/widgets/board_header.dart';
import '../../shared/presentation/widgets/error_view.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/section_header.dart';
import '../../shared/presentation/widgets/socket_visual.dart';
import '../../shared/presentation/widgets/status_banner.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../../shared/providers.dart';
import '../application/dashboard_controller.dart';
import 'sparkline.dart';

/// Banners in order of severity (W-03).
List<(BannerKind, String)> dashboardBanners(
  BoardSessionState s,
  DateTime nowUtc,
) {
  final out = <(BannerKind, String)>[];
  final ageOf = s.latestReading?.timestampUtc ?? s.board?.lastSeenUtc;
  final age = ageOf == null ? null : AppTime.age(nowUtc.difference(ageOf));
  if (s.status.link == LinkState.live && s.status.mains == MainsState.absent) {
    out.add((BannerKind.fault, DashboardStrings.mainsOffBanner));
  }
  if (s.status.link == LinkState.offline && s.hasData) {
    out.add((
      BannerKind.warning,
      DashboardStrings.offlineBanner(age ?? CommonStrings.noValue),
    ));
  }
  if (!s.status.serviceReachable && !s.loading) {
    final saved = s.savedAtUtc;
    out.add((
      BannerKind.warning,
      saved == null
          ? DashboardStrings.serviceBannerNoAge
          : DashboardStrings.serviceBanner(
              AppTime.age(nowUtc.difference(saved)),
            ),
    ));
  }
  return out;
}

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final justPaired = ref.watch(sessionProvider.select((s) => s.justPaired));
    if (justPaired) {
      return BoardSetupView(
        onComplete: () => ref.read(sessionProvider.notifier).completeSetup(),
      );
    }
    final view = ref.watch(dashboardProvider);
    final s = view.session;
    Future<void> refresh() async {
      await ref.read(boardSessionProvider.notifier).refresh();
      ref.invalidate(todayProvider);
    }

    if (s.loading && !s.hasData) return const Scaffold(body: LoadingView());
    if (!s.hasData && s.failure != null) {
      return Scaffold(
        body: ErrorView(failure: s.failure!, onRetry: refresh),
      );
    }
    final now = ref.read(clockProvider).nowUtc();
    final banners = dashboardBanners(s, now);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BoardHeader(
              title: s.board?.name ?? CommonStrings.appName,
              showBoardName: false,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.md,
                    Space.md,
                    Space.md,
                    Space.xl,
                  ),
                  children: [
                    for (final (kind, message) in banners) ...[
                      StatusBanner(kind: kind, message: message),
                      const SizedBox(height: Space.sm),
                    ],
                    FadeSlideIn(order: 0, child: _HeroCard(view: view)),
                    const SizedBox(height: Space.smd),
                    FadeSlideIn(order: 1, child: _TodayMetricsRow(view: view)),
                    const SizedBox(height: Space.smd),
                    FadeSlideIn(order: 2, child: _MainsStatusCard(view: view)),
                    const SectionHeader(DashboardStrings.sockets),
                    FadeSlideIn(
                      order: 3,
                      child: _SocketGrid(sockets: s.sockets),
                    ),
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

class _HeroCard extends ConsumerWidget {
  const _HeroCard({required this.view});
  final DashboardView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = view.reading;
    final live = view.session.status.isLive;
    final mains = view.session.status.mains;
    final sockets = view.session.sockets;
    final sync = ref.watch(commandSyncProvider);
    final anyOn = sockets.any((s) => s.confirmed == SwitchState.on);
    final isFault = live && mains == MainsState.absent;
    final isEnergised = live && mains == MainsState.present && anyOn;
    final tactile = context.tactile;
    final auraColor = isFault
        ? tactile.glowFault
        : isEnergised
        ? tactile.glowActive
        : null;
    final value = r == null
        ? CommonStrings.noValue
        : AppNumbers.watts(r.activePower.value);
    final traces = [
      for (final x in view.session.recentReadings) x.activePower.value,
    ];
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;

    return InstrumentCard(
      padding: EdgeInsets.zero,
      highlighted: isEnergised || isFault,
      glowColor: auraColor,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: auraColor == null
              ? null
              : RadialGradient(
                  center: const Alignment(0, -1.1),
                  radius: 1.25,
                  colors: [
                    auraColor.withValues(
                      alpha: isFault ? Emphasis.glowSoft : Emphasis.glowSoft,
                    ),
                    auraColor.withValues(alpha: 0),
                  ],
                ),
        ),
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    DashboardStrings.powerNow,
                    style: context.readings.label,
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
            if (sockets.length == 4) ...[
              const SizedBox(height: Space.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.sm,
                  vertical: Space.smd,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainer.withValues(
                    alpha: Emphasis.rim,
                  ),
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: Border.all(
                    color: context.colors.outlineVariant,
                    width: Sizes.hairline,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final s in sockets)
                      TactileSocketVisual(
                        state: s.confirmed,
                        pending: sync[SyncKeys.socket(s.number)] is SyncPending,
                        size: Sizes.socketMini,
                        badge: CommonStrings.socketBadge(s.number.value),
                        onTap: () => context.push(
                          Routes.socketDetail(s.number.value),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: Space.md),
            Semantics(
              label: r == null
                  ? DashboardStrings.noReadingYet
                  : DashboardStrings.powerSemantics(value),
              excludeSemantics: true,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: Space.sm,
                children: [
                  if (r == null)
                    Text(
                      value,
                      style: context.readings.reading.copyWith(
                        color: live ? null : context.colors.onSurfaceVariant,
                      ),
                    )
                  else
                    AnimatedReadingNumber(
                      value: r.activePower.value,
                      formatter: AppNumbers.watts,
                      style: context.readings.reading.copyWith(
                        color: live ? null : context.colors.onSurfaceVariant,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Text(
                      CommonStrings.unitW,
                      style: context.readings.readingUnit,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.sm),
            if (r == null)
              Text(DashboardStrings.noReadingYet, style: context.text.bodySmall)
            else
              AgeLabel(atUtc: r.timestampUtc, live: live),
            if (traces.length > 1) ...[
              const SizedBox(height: Space.md),
              InkWell(
                borderRadius: BorderRadius.circular(Radii.control),
                onTap: () => context.go(Routes.history),
                child: Semantics(
                  label: DashboardStrings.recentPower,
                  child: Sparkline(
                    values: traces,
                    color: live ? context.colors.primary : context.status.offline,
                    baseline: context.colors.outlineVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TodayMetricsRow extends StatelessWidget {
  const _TodayMetricsRow({required this.view});
  final DashboardView view;

  @override
  Widget build(BuildContext context) {
    final energy = view.todayEnergy;
    final cost = view.todayCost;
    final tariff = view.tariff;
    final live = view.session.status.isLive;
    final energyText = energy == null
        ? CommonStrings.noValue
        : AppNumbers.kwhFromWattHours(energy.value);
    final hasCost = tariff != null && cost != null;
    final costText = hasCost
        ? AppNumbers.cedisFromPesewas(cost.pesewas)
        : CommonStrings.noValue;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatMetricCard(
              icon: Icons.bolt_rounded,
              accent: live && energy != null
                  ? context.tactile.glowActive
                  : context.colors.outlineVariant,
              highlighted: live && energy != null,
              label: DashboardStrings.todaysEnergy,
              semanticsLabel:
                  '${DashboardStrings.todaysEnergy}, $energyText '
                  '${CommonStrings.unitKwh}',
              onTap: () => context.go(Routes.history),
              figure: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: Space.xs,
                children: [
                  if (energy == null)
                    Text(
                      CommonStrings.noValue,
                      style: context.readings.readingSmall,
                    )
                  else
                    AnimatedReadingNumber(
                      value: energy.value.toDouble(),
                      formatter: (v) => AppNumbers.kwhFromWattHours(v.round()),
                      style: context.readings.readingSmall.copyWith(
                        color: live ? null : context.colors.onSurfaceVariant,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xxs),
                    child: Text(
                      CommonStrings.unitKwh,
                      style: context.readings.readingSmallUnit,
                    ),
                  ),
                ],
              ),
              footer: Text(
                CommonStrings.wholeBoard,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall,
              ),
            ),
          ),
          const SizedBox(width: Space.smd),
          Expanded(
            child: _StatMetricCard(
              icon: Icons.payments_outlined,
              accent: live && hasCost
                  ? context.status.confirmed
                  : context.colors.primary,
              highlighted: live && hasCost,
              label: DashboardStrings.costToday,
              semanticsLabel: hasCost
                  ? '${DashboardStrings.costToday}, $costText cedis'
                  : DashboardStrings.setYourTariff,
              onTap: hasCost
                  ? () => context.go(Routes.history)
                  : () => context.push(Routes.tariff),
              figure: !hasCost
                  ? _SetTariffPrompt(loading: view.todayLoading)
                  : Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: Space.xs,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.xxs),
                          child: Text(
                            CommonStrings.currency,
                            style: context.readings.readingSmallUnit.copyWith(
                              color: context.colors.primary,
                            ),
                          ),
                        ),
                        AnimatedReadingNumber(
                          value: cost.pesewas.toDouble(),
                          formatter: (v) =>
                              AppNumbers.cedisFromPesewas(v.round()),
                          style: context.readings.readingSmall.copyWith(
                            color: live
                                ? null
                                : context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
              footer: hasCost
                  ? Text(
                      DashboardStrings.tariffLine(
                        tariff.name,
                        AppTime.date(tariff.setAtUtc),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall,
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatMetricCard extends StatelessWidget {
  const _StatMetricCard({
    required this.icon,
    required this.accent,
    required this.highlighted,
    required this.label,
    required this.semanticsLabel,
    required this.figure,
    required this.onTap,
    this.footer,
  });

  final IconData icon;
  final Color accent;
  final bool highlighted;
  final String label;
  final String semanticsLabel;
  final Widget figure;
  final VoidCallback onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: InstrumentCard(
        padding: EdgeInsets.zero,
        highlighted: highlighted,
        glowColor: accent,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: highlighted
                ? RadialGradient(
                    center: const Alignment(-0.85, -1.1),
                    radius: 1.35,
                    colors: [
                      accent.withValues(alpha: Emphasis.glowSoft),
                      accent.withValues(alpha: 0),
                    ],
                  )
                : null,
          ),
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: Sizes.numberBadge,
                    height: Sizes.numberBadge,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: Emphasis.subtle),
                      borderRadius: BorderRadius.circular(Radii.badge),
                      border: Border.all(
                        color: accent.withValues(alpha: Emphasis.disabled),
                        width: Sizes.hairline,
                      ),
                    ),
                    child: Icon(icon, size: Sizes.iconSm, color: accent),
                  ),
                  Icon(
                    Icons.north_east_rounded,
                    size: Sizes.iconSm,
                    color: context.colors.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: Space.smd),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.readings.label,
              ),
              const SizedBox(height: Space.xs),
              figure,
              if (footer != null) ...[
                const Spacer(),
                const SizedBox(height: Space.sm),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MainsStatusCard extends StatelessWidget {
  const _MainsStatusCard({required this.view});
  final DashboardView view;

  @override
  Widget build(BuildContext context) {
    final mains = view.session.status.mains;
    final live = view.session.status.isLive;
    final (chip, icon, accent) = switch (mains) {
      MainsState.present => (
        const StatusChip(
          kind: StatusKind.confirmed,
          label: DashboardStrings.mainsPresent,
          icon: Icons.bolt_rounded,
        ),
        Icons.bolt_rounded,
        live ? context.status.confirmed : context.colors.outlineVariant,
      ),
      MainsState.absent => (
        const StatusChip(
          kind: StatusKind.fault,
          label: DashboardStrings.mainsOff,
          icon: Icons.power_off_rounded,
        ),
        Icons.power_off_rounded,
        context.tactile.glowFault,
      ),
      MainsState.unknown => (
        const StatusChip(
          kind: StatusKind.offline,
          label: DashboardStrings.mainsUnknown,
          icon: Icons.help_outline_rounded,
        ),
        Icons.help_outline_rounded,
        context.colors.outlineVariant,
      ),
    };
    final activeGlow =
        mains == MainsState.absent || (mains == MainsState.present && live);
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;

    return InstrumentCard(
      padding: EdgeInsets.zero,
      highlighted: activeGlow,
      glowColor: accent,
      onTap: () => context.go(Routes.events),
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: activeGlow
              ? RadialGradient(
                  center: const Alignment(-0.9, 0),
                  radius: 1.4,
                  colors: [
                    accent.withValues(alpha: Emphasis.faint * 2.2),
                    accent.withValues(alpha: 0),
                  ],
                )
              : null,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.smd,
        ),
        child: Row(
          children: [
            Container(
              width: Sizes.numberBadge + Space.xs,
              height: Sizes.numberBadge + Space.xs,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: Emphasis.subtle),
                border: Border.all(
                  color: accent.withValues(alpha: Emphasis.disabled),
                  width: Sizes.hairline,
                ),
              ),
              child: Icon(icon, size: Sizes.iconMd, color: accent),
            ),
            const SizedBox(width: Space.smd),
            Expanded(
              child: Wrap(
                spacing: Space.sm,
                runSpacing: Space.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(DashboardStrings.mains, style: context.readings.label),
                  chip,
                  if (!live)
                    Text(
                      CommonStrings.lastKnown,
                      style: context.text.bodySmall?.copyWith(
                        color: context.status.pending,
                      ),
                    ),
                ],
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
    );
  }
}

class _SetTariffPrompt extends StatelessWidget {
  const _SetTariffPrompt({required this.loading});
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Text(CommonStrings.noValue, style: context.readings.readingSmall);
    }
    return Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.add_circle_outline_rounded,
            size: Sizes.iconSm,
            color: context.colors.primary,
          ),
          const SizedBox(width: Space.xs),
          Flexible(
            child: Text(
              DashboardStrings.setYourTariff,
              style: context.text.labelLarge?.copyWith(
                color: context.colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SocketGrid extends ConsumerWidget {
  const _SocketGrid({required this.sockets});
  final List<SocketUnit> sockets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(commandSyncProvider);
    Widget card(SocketUnit s) => _SocketCard(
      socket: s,
      pending: sync[SyncKeys.socket(s.number)] is SyncPending,
    );
    Widget row(int a) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: card(sockets[a])),
          const SizedBox(width: Space.smd),
          Expanded(child: card(sockets[a + 1])),
        ],
      ),
    );
    if (sockets.length < 4) return const SizedBox.shrink();
    return Column(
      children: [
        row(0),
        const SizedBox(height: Space.smd),
        row(2),
      ],
    );
  }
}

class _SocketCard extends StatelessWidget {
  const _SocketCard({required this.socket, required this.pending});
  final SocketUnit socket;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final on = socket.confirmed == SwitchState.on;
    final (kind, label, icon) = pending
        ? (StatusKind.pending, CommonStrings.pending, null)
        : switch (socket.confirmed) {
            SwitchState.on => (
              StatusKind.confirmed,
              CommonStrings.on,
              Icons.power_settings_new_rounded,
            ),
            SwitchState.off => (
              StatusKind.offline,
              CommonStrings.off,
              Icons.power_off_outlined,
            ),
            SwitchState.unknown => (
              StatusKind.offline,
              CommonStrings.unknown,
              Icons.help_outline_rounded,
            ),
          };
    final n = socket.number.value;
    return Semantics(
      button: true,
      label: DashboardStrings.socketCardSemantics(n, socket.name, label),
      excludeSemantics: true,
      child: InstrumentCard(
        highlighted: on || pending,
        glowColor: pending ? context.status.pending : context.tactile.glowActive,
        onTap: () => context.push(Routes.socketDetail(n)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TactileSocketVisual(
                  state: socket.confirmed,
                  pending: pending,
                  size: Sizes.socketMini,
                ),
                Text(
                  CommonStrings.socketBadge(n),
                  style: context.readings.readingSmallUnit.copyWith(
                    color: on
                        ? context.colors.primary
                        : context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.smd),
            Text(
              socket.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall,
            ),
            const Spacer(),
            const SizedBox(height: Space.smd),
            StatusChip(kind: kind, label: label, icon: icon),
          ],
        ),
      ),
    );
  }
}
