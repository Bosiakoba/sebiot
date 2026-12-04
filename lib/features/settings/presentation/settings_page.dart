import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/constants.dart';
import '../../../core/decimal_parse.dart';
import '../../../core/failure.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/board.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/confirm_dialog.dart';
import '../../shared/presentation/widgets/demo_tag.dart';
import '../../shared/presentation/widgets/error_view.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/section_header.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../../shared/providers.dart';
import '../application/settings_controller.dart';
import 'debug_panel.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(SettingsStrings.title),
        actions: const [
          DemoTag(),
          SizedBox(width: Space.md),
        ],
      ),
      body: switch (data) {
        AsyncData(:final value) => _SettingsBody(view: value),
        AsyncError(:final error) => ErrorView(
          failure: error is Failure ? error : UnknownFailure(error.toString()),
          onRetry: () => ref.invalidate(settingsProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _SettingsBody extends ConsumerWidget {
  const _SettingsBody({required this.view});
  final SettingsView view;

  Widget _badge(BuildContext context, IconData icon, {bool fault = false}) {
    final bg = fault
        ? context.status.fault.withValues(alpha: Emphasis.subtle)
        : context.colors.primaryContainer;
    final fg = fault ? context.status.fault : context.colors.onPrimaryContainer;
    return Container(
      width: Sizes.touch - Space.sm,
      height: Sizes.touch - Space.sm,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.control),
      ),
      child: Icon(icon, size: Sizes.iconMd, color: fg),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctl = ref.read(settingsProvider.notifier);
    final session = ref.watch(boardSessionProvider);
    final board = session.board;
    final live = session.status.isLive;
    final policySync =
        ref.watch(commandSyncProvider)[SyncKeys.policy] ?? const SyncIdle();
    final tariff = view.tariff;
    final isDemo = ref.watch(isDemoProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.xl),
      children: [
        const SectionHeader(SettingsStrings.account),
        FadeSlideIn(
          order: 0,
          child: InstrumentCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: _badge(context, Icons.person_outline_rounded),
                  title: Text(view.email ?? CommonStrings.noValue),
                ),
                const Divider(indent: Space.md),
                ListTile(
                  leading: _badge(
                    context,
                    Icons.logout_rounded,
                    fault: true,
                  ),
                  title: Text(
                    SettingsStrings.signOut,
                    style: TextStyle(color: context.status.fault),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: context.status.fault,
                  ),
                  onTap: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: SettingsStrings.signOutTitle,
                      body: SettingsStrings.signOutBody,
                      confirmLabel: SettingsStrings.signOut,
                      destructive: true,
                    );
                    if (ok) await ctl.signOut();
                  },
                ),
              ],
            ),
          ),
        ),
        const SectionHeader(SettingsStrings.board),
        FadeSlideIn(
          order: 1,
          child: InstrumentCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: _badge(context, Icons.electrical_services_rounded),
                  title: Text(board?.name ?? CommonStrings.noValue),
                  subtitle: Text(
                    SettingsStrings.boardIdLine(
                      board?.id ?? CommonStrings.noValue,
                    ),
                  ),
                ),
                const Divider(indent: Space.md),
                ListTile(
                  leading: _badge(context, Icons.wifi_rounded),
                  title: const Text(SettingsStrings.wifiSetup),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.wifi),
                ),
                const Divider(indent: Space.md),
                ListTile(
                  leading: _badge(
                    context,
                    Icons.link_off_rounded,
                    fault: true,
                  ),
                  title: const Text(SettingsStrings.unpair),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: SettingsStrings.unpairTitle,
                      body: SettingsStrings.unpairBody,
                      confirmLabel: SettingsStrings.unpairConfirm,
                      destructive: true,
                    );
                    if (ok) await ctl.unpair();
                  },
                ),
              ],
            ),
          ),
        ),
        const SectionHeader(SettingsStrings.afterPowerReturns),
        FadeSlideIn(
          order: 2,
          child: InstrumentCard(
            highlighted: policySync is SyncPending,
            glowColor: context.status.pending,
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: RadioGroup<RestorationPolicy>(
              groupValue: board?.policy,
              onChanged: (p) {
                if (p != null && live && policySync is! SyncPending) {
                  ctl.setPolicy(p);
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RadioListTile<RestorationPolicy>(
                    value: RestorationPolicy.restorePrevious,
                    enabled: live && policySync is! SyncPending,
                    title: const Text(SettingsStrings.policy1),
                  ),
                  RadioListTile<RestorationPolicy>(
                    value: RestorationPolicy.keepOff,
                    enabled: live && policySync is! SyncPending,
                    title: const Text(SettingsStrings.policy2),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.md,
                      Space.xs,
                      Space.md,
                      Space.sm,
                    ),
                    child: Text(
                      SettingsStrings.policyHelper,
                      style: context.text.bodySmall,
                    ),
                  ),
                  if (policySync is SyncPending || policySync is SyncConfirmed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.md,
                        0,
                        Space.md,
                        Space.sm,
                      ),
                      child: policySync is SyncPending
                          ? const StatusChip(
                              kind: StatusKind.pending,
                              label: CommonStrings.pending,
                            )
                          : const StatusChip(
                              kind: StatusKind.confirmed,
                              label: CommonStrings.confirmed,
                            ),
                    ),
                  if (policySync case SyncFailed(:final failure))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.md,
                        0,
                        Space.md,
                        Space.sm,
                      ),
                      child: Text(
                        FailureMessages.of(failure),
                        style: context.text.bodySmall?.copyWith(
                          color: context.status.fault,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SectionHeader(SettingsStrings.tariff),
        FadeSlideIn(
          order: 3,
          child: InstrumentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tariff == null)
                  Text(SettingsStrings.noTariff, style: context.text.titleSmall)
                else ...[
                  Text(
                    SettingsStrings.tariffSummary(
                      tariff.name,
                      AppTime.date(tariff.setAtUtc),
                    ),
                    style: context.text.titleSmall,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    tariff.isSingleRate
                        ? SettingsStrings.singleRate(
                            formatScaledDecimal(
                              tariff.blocks.single.rateMicroCedisPerKwh,
                              decimals: kRateDecimals,
                            ),
                          )
                        : SettingsStrings.blocks(tariff.blocks.length),
                    style: context.text.bodyMedium,
                  ),
                ],
                const SizedBox(height: Space.md),
                OutlinedButton.icon(
                  onPressed: () => context.push(Routes.tariff),
                  icon: Icon(
                    tariff == null ? Icons.add_rounded : Icons.edit_outlined,
                  ),
                  label: Text(
                    tariff == null
                        ? SettingsStrings.setTariff
                        : SettingsStrings.editTariff,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SectionHeader(SettingsStrings.about),
        InstrumentCard(
          onTap: isDemo ? () => openDebugPanel(context) : null,
          child: Row(
            children: [
              _badge(context, Icons.info_outline_rounded),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(CommonStrings.appName, style: context.text.titleSmall),
                    Text(
                      SettingsStrings.version(
                        SettingsStrings.appVersion,
                        SettingsStrings.appBuild,
                      ),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              if (isDemo)
                Icon(
                  Icons.developer_board_rounded,
                  size: Sizes.iconMd,
                  color: context.colors.primary,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
