import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/board_header.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/section_header.dart';
import '../../shared/presentation/widgets/socket_visual.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../../shared/providers.dart';
import 'debug_panel.dart';

class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  Widget _leadingBadge(BuildContext context, IconData icon) => Container(
    width: Sizes.touch - Space.sm,
    height: Sizes.touch - Space.sm,
    decoration: BoxDecoration(
      color: context.colors.primaryContainer,
      borderRadius: BorderRadius.circular(Radii.control),
    ),
    child: Icon(
      icon,
      size: Sizes.iconMd,
      color: context.colors.onPrimaryContainer,
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(boardSessionProvider);
    final sync = ref.watch(commandSyncProvider);
    final isDemo = ref.watch(isDemoProvider);
    final sockets = session.sockets;
    final anyOn = sockets.any((s) => s.confirmed == SwitchState.on);
    final tactile = context.tactile;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BoardHeader(
              title: CommonStrings.navMore,
              showSettingsAction: false,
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
                  if (sockets.length == 4) ...[
                    FadeSlideIn(
                      order: 0,
                      child: InstrumentCard(
                        highlighted: anyOn && session.status.isLive,
                        glowColor: tactile.glowActive,
                        padding: EdgeInsets.zero,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: anyOn && session.status.isLive
                                ? RadialGradient(
                                    center: const Alignment(0, -1.0),
                                    radius: 1.2,
                                    colors: [
                                      tactile.glowActive.withValues(
                                        alpha: Emphasis.glowSoft,
                                      ),
                                      tactile.glowActive.withValues(alpha: 0),
                                    ],
                                  )
                                : null,
                          ),
                          padding: const EdgeInsets.all(Space.md),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              for (final s in sockets)
                                TactileSocketVisual(
                                  state: s.confirmed,
                                  pending:
                                      sync[SyncKeys.socket(s.number)]
                                          is SyncPending,
                                  size: Sizes.socketMini,
                                  badge: CommonStrings.socketBadge(
                                    s.number.value,
                                  ),
                                  onTap: () => context.push(
                                    Routes.socketDetail(s.number.value),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                  ],
                  const SectionHeader(CommonStrings.toolsSection),
                  FadeSlideIn(
                    order: 1,
                    child: InstrumentCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: _leadingBadge(
                              context,
                              Icons.timer_outlined,
                            ),
                            title: const Text(
                              CommonStrings.timersAndSchedules,
                            ),
                            subtitle: const Text(CommonStrings.timersSubtitle),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(Routes.timers),
                          ),
                          const Divider(indent: Space.md),
                          ListTile(
                            leading: _leadingBadge(
                              context,
                              Icons.settings_outlined,
                            ),
                            title: const Text(CommonStrings.settingsAndPolicy),
                            subtitle: const Text(
                              CommonStrings.settingsSubtitle,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(Routes.settings),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SectionHeader(CommonStrings.quickShortcuts),
                  FadeSlideIn(
                    order: 2,
                    child: InstrumentCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: _leadingBadge(
                              context,
                              Icons.payments_outlined,
                            ),
                            title: const Text(SettingsStrings.tariff),
                            subtitle: const Text(CommonStrings.tariffSubtitle),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(Routes.tariff),
                          ),
                          const Divider(indent: Space.md),
                          ListTile(
                            leading: _leadingBadge(context, Icons.wifi_rounded),
                            title: const Text(SettingsStrings.wifiSetup),
                            subtitle: const Text(CommonStrings.wifiSubtitle),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(Routes.wifi),
                          ),
                          if (isDemo) ...[
                            const Divider(indent: Space.md),
                            ListTile(
                              leading: _leadingBadge(
                                context,
                                Icons.developer_board_rounded,
                              ),
                              title: const Text(SettingsStrings.debugTitle),
                              subtitle: const Text(
                                CommonStrings.simulatorSubtitle,
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => openDebugPanel(context),
                            ),
                          ],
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
    );
  }
}
