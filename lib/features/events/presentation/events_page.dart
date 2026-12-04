import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/constants.dart';
import '../../../core/failure.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/power_event.dart';
import '../../../domain/services/board_status_resolver.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/presentation/widgets/board_header.dart';
import '../../shared/presentation/widgets/empty_view.dart';
import '../../shared/presentation/widgets/error_view.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/section_header.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../../shared/providers.dart';
import '../application/events_controller.dart';

class EventsPage extends ConsumerWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    final ctl = ref.read(eventsProvider.notifier);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BoardHeader(title: EventStrings.title),
            Expanded(
              child: RefreshIndicator(
                onRefresh: ctl.refresh,
                child: switch (events) {
                  AsyncData(:final value) when value.isEmpty => ListView(
                    padding: const EdgeInsets.fromLTRB(
                      Space.md,
                      Space.md,
                      Space.md,
                      Space.xl,
                    ),
                    children: const [
                      _MainsHeroCard(totalEvents: 0, bufferedEvents: 0),
                      SizedBox(height: Space.lg),
                      EmptyView(
                        icon: Icons.electric_bolt_outlined,
                        title: EventStrings.emptyTitle,
                        body: EventStrings.emptyBody,
                      ),
                    ],
                  ),
                  AsyncData(:final value) => _EventList(
                    events: value,
                    nowUtc: ref.read(clockProvider).nowUtc(),
                  ),
                  AsyncError(:final error) => ListView(
                    padding: const EdgeInsets.all(Space.md),
                    children: [
                      ErrorView(
                        failure: error is Failure
                            ? error
                            : UnknownFailure(error.toString()),
                        onRetry: () => ref.invalidate(eventsProvider),
                      ),
                    ],
                  ),
                  _ => const LoadingView(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MainsHeroCard extends ConsumerWidget {
  const _MainsHeroCard({
    required this.totalEvents,
    required this.bufferedEvents,
  });

  final int totalEvents;
  final int bufferedEvents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(boardSessionProvider);
    final mains = session.status.mains;
    final live = session.status.isLive;
    final absent = mains == MainsState.absent;
    final accent = absent
        ? context.tactile.glowFault
        : mains == MainsState.present && live
        ? context.status.confirmed
        : context.colors.outlineVariant;
    final chip = switch (mains) {
      MainsState.present => const StatusChip(
        kind: StatusKind.confirmed,
        label: DashboardStrings.mainsPresent,
        icon: Icons.bolt_rounded,
      ),
      MainsState.absent => const StatusChip(
        kind: StatusKind.fault,
        label: DashboardStrings.mainsOff,
        icon: Icons.power_off_rounded,
      ),
      MainsState.unknown => const StatusChip(
        kind: StatusKind.offline,
        label: DashboardStrings.mainsUnknown,
        icon: Icons.help_outline_rounded,
      ),
    };
    return FadeSlideIn(
      order: 0,
      child: InstrumentCard(
        highlighted: absent || (mains == MainsState.present && live),
        glowColor: accent,
        onTap: () => context.push(Routes.settings),
        padding: EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.8, -1.0),
              radius: 1.3,
              colors: [
                accent.withValues(alpha: Emphasis.glowSoft),
                accent.withValues(alpha: 0),
              ],
            ),
          ),
          padding: const EdgeInsets.all(Space.md),
          child: Row(
            children: [
              Container(
                width: Sizes.sheetIconOrb,
                height: Sizes.sheetIconOrb,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: Emphasis.subtle),
                  border: Border.all(
                    color: accent.withValues(alpha: Emphasis.disabled),
                    width: Sizes.hairline,
                  ),
                ),
                child: Icon(
                  absent ? Icons.power_off_rounded : Icons.bolt_rounded,
                  color: accent,
                  size: Sizes.iconLg,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    chip,
                    const SizedBox(height: Space.xs),
                    Text(
                      EventStrings.recordedSummary(totalEvents, bufferedEvents),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList({required this.events, required this.nowUtc});
  final List<PowerEvent> events;
  final DateTime nowUtc;

  String _heading(DateTime utc) {
    final day = AppTime.startOfDay(utc);
    final today = AppTime.startOfDay(nowUtc);
    if (day == today) return EventStrings.today;
    if (day == today.subtract(const Duration(days: 1))) {
      return EventStrings.yesterday;
    }
    return AppTime.date(utc);
  }

  @override
  Widget build(BuildContext context) {
    final buffered = events.where((e) => e.bufferedOnBoard).length;
    final children = <Widget>[
      const SizedBox(height: Space.md),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.md),
        child: _MainsHeroCard(
          totalEvents: events.length,
          bufferedEvents: buffered,
        ),
      ),
    ];
    String? last;
    final group = <Widget>[];
    var groupIndex = 1;
    void flush() {
      if (group.isEmpty) return;
      final idx = groupIndex++;
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          child: FadeSlideIn(
            order: idx,
            child: InstrumentCard(
              padding: EdgeInsets.zero,
              child: Column(children: [...group]),
            ),
          ),
        ),
      );
      group.clear();
    }

    for (final e in events) {
      final h = _heading(e.outageStartUtc);
      if (h != last) {
        flush();
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            child: SectionHeader(h),
          ),
        );
        last = h;
      } else {
        group.add(const Divider(indent: Space.md + Sizes.touch));
      }
      group.add(EventRow(event: e));
    }
    flush();
    children.add(const SizedBox(height: Space.xl));
    return ListView(children: children);
  }
}

/// One outage: icon, title, times and duration, sync badge, and tap to
/// inspect full details in a tactile bottom sheet.
class EventRow extends ConsumerStatefulWidget {
  const EventRow({super.key, required this.event});
  final PowerEvent event;

  @override
  ConsumerState<EventRow> createState() => _EventRowState();
}

class _EventRowState extends ConsumerState<EventRow> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.event.isOngoing) {
      _timer = Timer.periodic(kOngoingDurationRefreshEvery, (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(EventRow old) {
    super.didUpdateWidget(old);
    if (!widget.event.isOngoing) _timer?.cancel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _openDetail(BuildContext context, DateTime now) =>
      showTactileSheet<void>(
        context: context,
        builder: (c) {
          final e = widget.event;
          final ongoing = e.isOngoing;
          final dur = ongoing
              ? AppTime.duration(now.difference(e.outageStartUtc))
              : AppTime.duration(e.duration!);
          Widget infoRow(String k, String v) => Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(k, style: c.readings.label)),
                const SizedBox(width: Space.md),
                Flexible(
                  child: Text(
                    v,
                    textAlign: TextAlign.end,
                    style: c.text.bodyMedium,
                  ),
                ),
              ],
            ),
          );
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TactileSheetHeader(
                icon: ongoing
                    ? Icons.power_off_rounded
                    : Icons.electric_bolt_rounded,
                accentColor: ongoing ? c.status.fault : c.colors.primary,
                title: ongoing
                    ? EventStrings.outageOngoing
                    : EventStrings.episodeDetailTitle,
              ),
              const SizedBox(height: Space.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.md,
                  vertical: Space.xs,
                ),
                decoration: BoxDecoration(
                  color: c.colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: Border.all(
                    color: c.colors.outlineVariant,
                    width: Sizes.hairline,
                  ),
                ),
                child: Column(
                  children: [
                    infoRow(
                      EventStrings.startedAt,
                      AppTime.dateTime(e.outageStartUtc),
                    ),
                    const Divider(),
                    infoRow(
                      EventStrings.restoredAt,
                      ongoing
                          ? EventStrings.stillOngoing
                          : AppTime.dateTime(e.restoredUtc!),
                    ),
                    const Divider(),
                    infoRow(EventStrings.durationLabel, dur),
                    const Divider(),
                    infoRow(
                      EventStrings.syncSource,
                      e.bufferedOnBoard
                          ? EventStrings.bufferedDelivery
                          : EventStrings.liveAlert,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(c).pop(),
                      child: const Text(CommonStrings.close),
                    ),
                  ),
                  const SizedBox(width: Space.smd),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(c).pop();
                        context.push(Routes.settings);
                      },
                      child: const Text(EventStrings.checkPolicy),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final now = ref.read(clockProvider).nowUtc();
    final ongoing = e.isOngoing;
    final detail = ongoing
        ? EventStrings.ongoing(
            AppTime.dateTime(e.outageStartUtc),
            AppTime.duration(now.difference(e.outageStartUtc)),
          )
        : EventStrings.finished(
            AppTime.dateTime(e.outageStartUtc),
            AppTime.time(e.restoredUtc!),
            AppTime.duration(e.duration!),
          );
    final color = ongoing
        ? context.status.fault
        : context.colors.onSurfaceVariant;
    return InkWell(
      onTap: () => _openDetail(context, now),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: Sizes.touch - Space.sm,
              height: Sizes.touch - Space.sm,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: Emphasis.subtle),
              ),
              child: Icon(
                ongoing ? Icons.power_off_rounded : Icons.power_outlined,
                size: Sizes.iconMd,
                color: color,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ongoing ? EventStrings.outageOngoing : EventStrings.outage,
                    style: context.text.titleSmall?.copyWith(
                      color: ongoing ? context.status.fault : null,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(detail, style: context.text.bodySmall),
                  if (e.bufferedOnBoard) ...[
                    const SizedBox(height: Space.sm),
                    const Tooltip(
                      message: EventStrings.syncedLaterTooltip,
                      triggerMode: TooltipTriggerMode.tap,
                      child: StatusChip(
                        kind: StatusKind.pending,
                        label: EventStrings.syncedLater,
                        icon: Icons.cloud_sync_outlined,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Space.xs),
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
