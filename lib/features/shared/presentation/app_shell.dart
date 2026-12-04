import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../application/session_controller.dart';
import 'widgets/theme_access.dart';

/// Floating capsule bottom navigation with five destinations. Each tab keeps
/// its own stack. Back on a tab root goes to the Dashboard, then exits.
/// Hidden while the post-pairing animated setup sequence is playing.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _destinations = [
    (Icons.home_outlined, Icons.home_rounded, CommonStrings.navDashboard),
    (Icons.power_outlined, Icons.power_rounded, CommonStrings.navSockets),
    (
      Icons.insert_chart_outlined_rounded,
      Icons.insert_chart_rounded,
      CommonStrings.navHistory,
    ),
    (
      Icons.electric_bolt_outlined,
      Icons.electric_bolt_rounded,
      CommonStrings.navEvents,
    ),
    (Icons.tune_outlined, Icons.tune_rounded, CommonStrings.navMore),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tactile = context.tactile;
    final colors = context.colors;
    final inSetup = ref.watch(sessionProvider.select((s) => s.justPaired));
    return PopScope(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: inSetup
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.sm,
                    Space.xs,
                    Space.sm,
                    Space.sm,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tactile.dockBackground,
                      borderRadius: BorderRadius.circular(Radii.dock),
                      border: Border.all(
                        color: colors.outlineVariant,
                        width: Sizes.hairline,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: tactile.dockShadow,
                          blurRadius: Sizes.dockBlur,
                          spreadRadius: Sizes.dockSpread,
                          offset: const Offset(0, Space.xs),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.dock),
                      child: NavigationBar(
                        selectedIndex: shell.currentIndex,
                        onDestinationSelected: (i) => shell.goBranch(
                          i,
                          initialLocation: i == shell.currentIndex,
                        ),
                        destinations: [
                          for (final (icon, selected, label) in _destinations)
                            NavigationDestination(
                              icon: Icon(icon),
                              selectedIcon: Icon(selected),
                              label: label,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
