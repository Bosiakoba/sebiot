import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../domain/repositories/simulator_controls.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../../shared/providers.dart';

/// Opens the simulator switches in a tactile bottom sheet (dev flavour only).
Future<void> openDebugPanel(BuildContext context) => showTactileSheet<void>(
  context: context,
  builder: (_) => const _DebugPanel(),
);

class _DebugPanel extends ConsumerStatefulWidget {
  const _DebugPanel();

  @override
  ConsumerState<_DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends ConsumerState<_DebugPanel> {
  static const _delays = [
    (SettingsStrings.debugAckNormal, Duration(milliseconds: 600)),
    (SettingsStrings.debugAckSlow, Duration(seconds: 3)),
    (SettingsStrings.debugAckTimeout, Duration(seconds: 12)),
  ];

  void _act(SimulatorControls sim, void Function(SimulatorControls) f) {
    f(sim);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final sim = ref.watch(simulatorControlsProvider);
    if (sim == null) return const SizedBox.shrink();
    Widget action(
      String label,
      IconData icon,
      void Function(SimulatorControls) f,
    ) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: Sizes.touch - Space.sm,
        height: Sizes.touch - Space.sm,
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        child: Icon(icon, size: Sizes.iconMd, color: context.colors.primary),
      ),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _act(sim, f),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TactileSheetHeader(
          icon: Icons.developer_board_rounded,
          title: SettingsStrings.debugTitle,
          subtitle: CommonStrings.simulatorSubtitle,
        ),
        const SizedBox(height: Space.lg),
        Text(SettingsStrings.debugAckDelay, style: context.readings.label),
        const SizedBox(height: Space.sm),
        SegmentedButton<Duration>(
          showSelectedIcon: false,
          segments: [
            for (final (l, d) in _delays)
              ButtonSegment(value: d, label: Text(l)),
          ],
          selected: {sim.ackDelay},
          onSelectionChanged: (s) => _act(sim, (x) => x.ackDelay = s.first),
        ),
        const SizedBox(height: Space.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(SettingsStrings.debugBoardOnline),
          value: sim.boardOnline,
          onChanged: (v) => _act(sim, (x) => x.boardOnline = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(SettingsStrings.debugService),
          value: sim.serviceReachable,
          onChanged: (v) => _act(sim, (x) => x.serviceReachable = v),
        ),
        const Divider(),
        action(
          SettingsStrings.debugReject,
          Icons.block_rounded,
          (x) => x.rejectNextCommand(),
        ),
        if (sim.mainsPresent)
          action(
            SettingsStrings.debugStartOutage,
            Icons.power_off_rounded,
            (x) => x.startOutage(),
          )
        else
          action(
            SettingsStrings.debugRestore,
            Icons.power_rounded,
            (x) => x.restoreMains(),
          ),
        action(
          SettingsStrings.debugBuffered,
          Icons.cloud_sync_outlined,
          (x) => x.addBufferedEvents(),
        ),
        action(
          SettingsStrings.debugExpire,
          Icons.lock_clock_outlined,
          (x) => x.expireSession(),
        ),
        action(
          SettingsStrings.debugReset,
          Icons.restart_alt_rounded,
          (x) => x.resetToEmpty(),
        ),
      ],
    );
  }
}
