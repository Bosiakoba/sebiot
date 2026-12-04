import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/failure.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/presentation/widgets/demo_tag.dart';
import '../../shared/presentation/widgets/error_view.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/status_banner.dart';
import '../application/timers_controller.dart';
import 'countdown_tab.dart';
import 'schedules_tab.dart';

class TimersPage extends ConsumerWidget {
  const TimersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(timersProvider);
    final live = ref.watch(linkLiveProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(TimerStrings.title),
          actions: const [
            DemoTag(),
            SizedBox(width: Space.md),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: TimerStrings.countdownTab),
              Tab(text: TimerStrings.schedulesTab),
            ],
          ),
        ),
        floatingActionButton: Builder(
          builder: (context) {
            final tab = DefaultTabController.of(context);
            return ListenableBuilder(
              listenable: tab,
              builder: (context, _) => tab.index == 1 && data.hasValue
                  ? FloatingActionButton.extended(
                      onPressed: live ? () => openScheduleForm(context) : null,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(TimerStrings.addSchedule),
                    )
                  : const SizedBox.shrink(),
            );
          },
        ),
        body: Column(
          children: [
            if (!live)
              const Padding(
                padding: EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 0),
                child: StatusBanner(
                  kind: BannerKind.warning,
                  message: TimerStrings.offlineMessage,
                ),
              ),
            Expanded(
              child: switch (data) {
                AsyncData(:final value) => TabBarView(
                  children: [
                    CountdownTab(countdowns: value.countdowns, live: live),
                    SchedulesTab(schedules: value.schedules, live: live),
                  ],
                ),
                AsyncError(:final error) => ErrorView(
                  failure: error is Failure
                      ? error
                      : UnknownFailure(error.toString()),
                  onRetry: () => ref.invalidate(timersProvider),
                ),
                _ => const LoadingView(),
              },
            ),
          ],
        ),
      ),
    );
  }
}
