import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/number_format.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../../domain/services/board_status_resolver.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/socket_visual.dart';
import '../../shared/presentation/widgets/status_banner.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../../timers/application/timers_controller.dart';
import '../../timers/presentation/countdown_remaining_label.dart';
import '../../timers/presentation/schedules_tab.dart';
import '../../timers/presentation/set_timer_sheet.dart';
import '../application/sockets_controller.dart';
import 'rename_socket_sheet.dart';
import 'socket_card.dart';

/// Bespoke single-socket control screen inspired by tactile smart-plug
/// hardware: sculpted socket face with ambient radial glow, overlapping
/// circular orb controls, whole-board telemetry, and stacked dark info cards.
class SocketDetailPage extends ConsumerWidget {
  const SocketDetailPage({super.key, required this.socketNumber});

  final SocketNumber socketNumber;

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    bool desiredOn,
  ) async {
    final f = await ref
        .read(socketsControllerProvider.notifier)
        .toggle(socketNumber, on: desiredOn);
    if (f != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(FailureMessages.of(f))));
    }
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final name = await showRenameSocketSheet(context, initial: current);
    if (name != null && name.trim() != current) {
      await ref
          .read(socketsControllerProvider.notifier)
          .rename(socketNumber, name);
    }
  }

  Future<void> _setTimer(
    BuildContext context,
    WidgetRef ref,
    SocketUnit socket,
  ) async {
    final choice = await showSetTimerSheet(
      context,
      socketName: socket.name,
      currentState: socket.confirmed,
    );
    if (choice == null) return;
    await ref
        .read(timersProvider.notifier)
        .setCountdown(socketNumber, target: choice.$1, after: choice.$2);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final socketsView = ref.watch(socketsViewProvider);
    final dashboard = ref.watch(dashboardProvider);
    final timersData = ref.watch(timersProvider).value;
    final row = socketsView.rows
        .where((r) => r.socket.number == socketNumber)
        .firstOrNull;
    if (row == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(SocketStrings.socketDetails)),
        body: const SizedBox.shrink(),
      );
    }

    final socket = row.socket;
    final on = socket.confirmed == SwitchState.on;
    final live = socketsView.live;
    final canSwitch = live && !row.isPending;
    final mainsAbsent =
        dashboard.session.status.link == LinkState.live &&
        dashboard.session.status.mains == MainsState.absent;
    final tactile = context.tactile;
    final auraColor = mainsAbsent
        ? tactile.glowFault
        : row.isPending
        ? context.status.pending
        : on && live
        ? tactile.glowActive
        : null;
    final (kind, label, icon) = SocketCard.statusOf(row);
    final failed = row.sync is SyncFailed
        ? (row.sync as SyncFailed).failure
        : row.nameSync is SyncFailed
        ? (row.nameSync as SyncFailed).failure
        : null;
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;
    final reading = dashboard.reading;
    final todayEnergy = dashboard.todayEnergy;
    final socketSchedules =
        timersData?.schedules.where((s) => s.socket == socketNumber).toList() ??
        const [];
    final countdown = timersData?.countdowns
        .where((c) => c.socket == socketNumber)
        .firstOrNull;
    final countdownSync =
        ref.watch(commandSyncProvider)[SyncKeys.countdown(socketNumber)] ??
        const SyncIdle();
    final countdownPending = countdownSync is SyncPending;

    return Scaffold(
      body: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: auraColor == null
              ? null
              : RadialGradient(
                  center: const Alignment(0, -0.78),
                  radius: 0.95,
                  colors: [
                    auraColor.withValues(alpha: Emphasis.glowStrong),
                    auraColor.withValues(alpha: Emphasis.faint),
                    context.colors.surface.withValues(alpha: 0),
                  ],
                ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.md,
                  Space.sm,
                  Space.md,
                  Space.sm,
                ),
                child: Row(
                  children: [
                    TactileOrbButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: SocketStrings.back,
                      onTap: () => context.pop(),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            socket.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleMedium,
                          ),
                          Text(
                            CommonStrings.socketNumber(socketNumber.value),
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TactileOrbButton(
                      icon: Icons.edit_outlined,
                      tooltip: SocketStrings.renameTitle,
                      onTap: live && row.nameSync is! SyncPending
                          ? () => _rename(context, ref, socket.name)
                          : null,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.md,
                    Space.md,
                    Space.md,
                    Space.xl,
                  ),
                  children: [
                    FadeSlideIn(
                order: 0,
                child: Column(
                  children: [
                    SizedBox(
                      height: Sizes.socketShowcase + Space.xl + Space.sm,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        clipBehavior: Clip.none,
                        children: [
                          TactileSocketShowcase(
                            state: socket.confirmed,
                            pending: row.isPending,
                            fault: mainsAbsent,
                          ),
                          Positioned(
                            bottom: 0,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TactileOrbButton(
                                  icon: Icons.calendar_today_outlined,
                                  tooltip: TimerStrings.addSchedule,
                                  onTap: live
                                      ? () => openScheduleForm(
                                          context,
                                          initialSocket: socketNumber,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: Space.md),
                                _HeroPowerOrb(
                                  on: on,
                                  pending: row.isPending,
                                  enabled: canSwitch,
                                  onTap: canSwitch
                                      ? () => _toggle(context, ref, !on)
                                      : null,
                                ),
                                const SizedBox(width: Space.md),
                                TactileOrbButton(
                                  icon: Icons.timer_outlined,
                                  tooltip: TimerStrings.setTimer,
                                  active: countdown != null || countdownPending,
                                  onTap: live && !countdownPending
                                      ? () => _setTimer(context, ref, socket)
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.md),
                    StatusChip(
                      kind: kind,
                      label: label,
                      icon: icon,
                      emphasised:
                          row.sync is SyncConfirmed && !context.reduceMotion,
                    ),
                    if (countdownPending) ...[
                      const SizedBox(height: Space.sm),
                      const StatusChip(
                        kind: StatusKind.pending,
                        label: CommonStrings.pending,
                      ),
                    ] else if (countdown != null) ...[
                      const SizedBox(height: Space.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.smd,
                          vertical: Space.xs,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.primaryContainer.withValues(
                            alpha: Emphasis.rim,
                          ),
                          borderRadius: BorderRadius.circular(Radii.chip),
                          border: Border.all(
                            color: context.colors.primary.withValues(
                              alpha: Emphasis.disabled,
                            ),
                            width: Sizes.hairline,
                          ),
                        ),
                        child: CountdownRemainingLabel(countdown: countdown),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: Space.lg),
              if (!live) ...[
                const StatusBanner(
                  kind: BannerKind.warning,
                  message: SocketStrings.offlineBanner,
                ),
                const SizedBox(height: Space.md),
              ],
              if (failed != null) ...[
                InstrumentCard(
                  highlighted: true,
                  glowColor: context.status.fault,
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: context.status.fault,
                        size: Sizes.iconMd,
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Text(
                          FailureMessages.of(failed),
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurface,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(socketsControllerProvider.notifier)
                            .dismiss(socketNumber),
                        child: const Text(CommonStrings.dismiss),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.md),
              ],
              FadeSlideIn(
                order: 1,
                child: InstrumentCard(
                  onTap: () => context.go(Routes.history),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.md,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _MetricColumn(
                              label: DashboardStrings.powerNow,
                              value: reading == null
                                  ? CommonStrings.noValue
                                  : AppNumbers.watts(reading.activePower.value),
                              unit: CommonStrings.unitW,
                            ),
                          ),
                          const SizedBox(
                            height: Sizes.touch,
                            child: VerticalDivider(width: Sizes.hairline),
                          ),
                          Expanded(
                            child: _MetricColumn(
                              label: DashboardStrings.todaysEnergy,
                              value: todayEnergy == null
                                  ? CommonStrings.noValue
                                  : AppNumbers.kwhFromWattHours(
                                      todayEnergy.value,
                                    ),
                              unit: CommonStrings.unitKwh,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        CommonStrings.wholeBoard,
                        style: context.text.labelSmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.smd),
              FadeSlideIn(
                order: 2,
                child: InstrumentCard(
                  highlighted: on,
                  glowColor: tactile.glowActive,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          SocketStrings.powerControl,
                          style: context.text.titleSmall,
                        ),
                      ),
                      Semantics(
                        label: SocketCard.semanticsOf(row, live: live),
                        toggled: on,
                        enabled: canSwitch,
                        excludeSemantics: true,
                        child: Switch(
                          value: on,
                          onChanged: canSwitch
                              ? (v) => _toggle(context, ref, v)
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.smd),
              FadeSlideIn(
                order: 3,
                child: InstrumentCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.electrical_services_rounded,
                          color: context.colors.primary,
                        ),
                        title: Text(socket.name),
                        subtitle: const Text(SocketStrings.renameHint),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: live && row.nameSync is! SyncPending
                            ? () => _rename(context, ref, socket.name)
                            : null,
                      ),
                      const Divider(indent: Space.md),
                      ListTile(
                        leading: const Icon(Icons.home_outlined),
                        title: Text(
                          dashboard.session.board?.name ?? CommonStrings.appName,
                        ),
                        subtitle: Text(
                          SocketStrings.boardLocationLine(socketNumber.value),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(Routes.settings),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.smd),
              FadeSlideIn(
                order: 4,
                child: InstrumentCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.timer_outlined,
                          color: countdown != null || countdownPending
                              ? context.colors.primary
                              : context.colors.onSurfaceVariant,
                        ),
                        title: const Text(SocketStrings.activeCountdown),
                        subtitle: countdownPending
                            ? const Align(
                                alignment: Alignment.centerLeft,
                                child: StatusChip(
                                  kind: StatusKind.pending,
                                  label: CommonStrings.pending,
                                ),
                              )
                            : countdown != null
                            ? CountdownRemainingLabel(
                                countdown: countdown,
                                showIcon: false,
                              )
                            : switch (countdownSync) {
                                SyncFailed(:final failure) => Text(
                                  FailureMessages.of(failure),
                                  style: context.text.bodySmall?.copyWith(
                                    color: context.status.fault,
                                  ),
                                ),
                                _ => const Text(TimerStrings.noTimer),
                              },
                        trailing: countdown != null
                            ? TextButton(
                                onPressed: live && !countdownPending
                                    ? () => ref
                                          .read(timersProvider.notifier)
                                          .cancelCountdown(socketNumber)
                                    : null,
                                child: const Text(TimerStrings.cancel),
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: live && !countdownPending
                            ? () => _setTimer(context, ref, socket)
                            : null,
                      ),
                      const Divider(indent: Space.md),
                      ListTile(
                        leading: const Icon(Icons.event_repeat_rounded),
                        title: const Text(SocketStrings.schedulesForSocket),
                        subtitle: Text(
                          socketSchedules.isEmpty
                              ? SocketStrings.noSchedulesForSocket
                              : SocketStrings.schedulesCount(
                                  socketSchedules.length,
                                ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(Routes.timers),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPowerOrb extends StatelessWidget {
  const _HeroPowerOrb({
    required this.on,
    required this.pending,
    required this.enabled,
    required this.onTap,
  });

  final bool on;
  final bool pending;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tactile = context.tactile;
    final c = context.colors;
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;
    final active = on && enabled;
    return Semantics(
      button: true,
      toggled: on,
      enabled: enabled,
      label: SocketStrings.togglePowerSemantics,
      excludeSemantics: true,
      child: Material(
        color: c.surface.withValues(alpha: 0),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            width: Sizes.orbPowerHero,
            height: Sizes.orbPowerHero,
            padding: const EdgeInsets.all(Space.xs + Space.xxs),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tactile.orbOuter,
              border: Border.all(
                color: pending
                    ? context.status.pending
                    : active
                    ? c.primary
                    : c.outlineVariant,
                width: active || pending
                    ? Sizes.progressStroke
                    : Sizes.hairline,
              ),
              boxShadow: [
                if (active || pending)
                  BoxShadow(
                    color: (pending ? context.status.pending : tactile.glowActive)
                        .withValues(alpha: Emphasis.glowStrong),
                    blurRadius: Space.lg,
                    spreadRadius: Sizes.hairline,
                  ),
              ],
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tactile.orbInner,
              ),
              child: Center(
                child: pending
                    ? SizedBox.square(
                        dimension: Sizes.iconLg,
                        child: CircularProgressIndicator(
                          strokeWidth: Sizes.progressStroke,
                          color: context.status.pending,
                        ),
                      )
                    : Icon(
                        Icons.power_settings_new_rounded,
                        size: Sizes.iconLg + Space.xs,
                        color: !enabled
                            ? c.onSurfaceVariant.withValues(
                                alpha: Emphasis.disabled,
                              )
                            : on
                            ? c.primary
                            : c.onSurface,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: context.readings.label, textAlign: TextAlign.center),
      const SizedBox(height: Space.xs),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: Space.xs,
        children: [
          Text(value, style: context.readings.readingSmall),
          Text(unit, style: context.readings.readingSmallUnit),
        ],
      ),
    ],
  );
}
