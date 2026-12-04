import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../../domain/value_objects/socket_number.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/board_header.dart';
import '../../shared/presentation/widgets/error_view.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/socket_visual.dart';
import '../../shared/presentation/widgets/status_banner.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/sockets_controller.dart';
import 'rename_socket_sheet.dart';
import 'socket_card.dart';

class SocketsPage extends ConsumerWidget {
  const SocketsPage({super.key});

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    SocketNumber n,
    String current,
  ) async {
    final name = await showRenameSocketSheet(context, initial: current);
    if (name != null && name.trim() != current) {
      await ref.read(socketsControllerProvider.notifier).rename(n, name);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(socketsViewProvider);
    final session = ref.watch(boardSessionProvider);
    ref.listen(commandSyncProvider, (prev, next) {
      for (final n in SocketNumber.all) {
        final k = SyncKeys.socket(n);
        if (next[k] is SyncConfirmed && prev?[k] is! SyncConfirmed) {
          final on =
              ref.read(boardSessionProvider).socket(n)?.confirmed ==
              SwitchState.on;
          SemanticsService.sendAnnouncement(
            View.of(context),
            CommonStrings.announceSocketConfirmed(n.value, on),
            Directionality.of(context),
          );
        }
      }
    });
    if (session.loading && !session.hasData) {
      return const Scaffold(body: LoadingView());
    }
    if (!session.hasData && session.failure != null) {
      return Scaffold(
        body: ErrorView(
          failure: session.failure!,
          onRetry: ref.read(boardSessionProvider.notifier).refresh,
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BoardHeader(title: SocketStrings.title),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  Space.md,
                  Space.sm,
                  Space.md,
                  Space.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeSlideIn(
                      order: 0,
                      child: _BoardControlStage(view: view),
                    ),
                    const SizedBox(height: Space.sm),
                    Text(
                      SocketStrings.caption,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                    if (!view.live) ...[
                      const StatusBanner(
                        kind: BannerKind.warning,
                        message: SocketStrings.offlineBanner,
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                    for (var i = 0; i < view.rows.length; i++) ...[
                      FadeSlideIn(
                        order: i + 1,
                        child: SocketCard(
                          row: view.rows[i],
                          live: view.live,
                          onOpen: () => context.push(
                            Routes.socketDetail(
                              view.rows[i].socket.number.value,
                            ),
                          ),
                          onToggle: (on) async {
                            final f = await ref
                                .read(socketsControllerProvider.notifier)
                                .toggle(view.rows[i].socket.number, on: on);
                            if (f != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(FailureMessages.of(f))),
                              );
                            }
                          },
                          onRename: () => _rename(
                            context,
                            ref,
                            view.rows[i].socket.number,
                            view.rows[i].socket.name,
                          ),
                          onDismiss: () => ref
                              .read(socketsControllerProvider.notifier)
                              .dismiss(view.rows[i].socket.number),
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                    ],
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

/// Tactile board strip stage with warm radial glow when any socket is ON and
/// flanking quick-access orb buttons for Timers and Schedules.
class _BoardControlStage extends StatelessWidget {
  const _BoardControlStage({required this.view});
  final SocketsView view;

  @override
  Widget build(BuildContext context) {
    final anyOn = view.rows.any((r) => r.socket.confirmed == SwitchState.on);
    final tactile = context.tactile;
    final aura = anyOn && view.live ? tactile.glowActive : null;
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;

    return InstrumentCard(
      padding: EdgeInsets.zero,
      highlighted: aura != null,
      glowColor: aura,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: aura == null
              ? null
              : RadialGradient(
                  center: const Alignment(0, -0.9),
                  radius: 1.2,
                  colors: [
                    aura.withValues(alpha: Emphasis.glowSoft),
                    aura.withValues(alpha: 0),
                  ],
                ),
        ),
        padding: const EdgeInsets.fromLTRB(
          Space.md,
          Space.smd,
          Space.md,
          Space.smd,
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final r in view.rows)
                  TactileSocketVisual(
                    state: r.socket.confirmed,
                    pending: r.isPending,
                    size: Sizes.socketMini,
                    badge: CommonStrings.socketBadge(r.socket.number.value),
                    onTap: () => context.push(
                      Routes.socketDetail(r.socket.number.value),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TactileOrbButton(
                  icon: Icons.calendar_today_outlined,
                  tooltip: TimerStrings.schedulesTab,
                  onTap: () => context.push(Routes.timers),
                ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                    child: Text(
                      SocketStrings.openSocketHint,
                      textAlign: TextAlign.center,
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                TactileOrbButton(
                  icon: Icons.timer_outlined,
                  tooltip: TimerStrings.countdownTab,
                  onTap: () => context.push(Routes.timers),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
