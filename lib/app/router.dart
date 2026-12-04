import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/value_objects/socket_number.dart';
import '../features/auth/presentation/sign_in_page.dart';
import '../features/auth/presentation/splash_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/events/presentation/events_page.dart';
import '../features/history/presentation/history_page.dart';
import '../features/pairing/presentation/pair_page.dart';
import '../features/settings/presentation/more_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/settings/presentation/tariff_editor_page.dart';
import '../features/settings/presentation/wifi_help_page.dart';
import '../features/shared/application/session_controller.dart';
import '../features/shared/presentation/app_shell.dart';
import '../features/sockets/presentation/socket_detail_page.dart';
import '../features/sockets/presentation/sockets_page.dart';
import '../features/timers/presentation/timers_page.dart';

/// Route paths.
abstract final class Routes {
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const pair = '/pair';
  static const dashboard = '/dashboard';
  static const sockets = '/sockets';
  static const socketDetailPattern = '/socket/:number';
  static String socketDetail(int n) => '/socket/$n';
  static const history = '/history';
  static const events = '/events';
  static const more = '/more';
  static const timers = '/more/timers';
  static const settings = '/more/settings';
  static const tariff = '/more/settings/tariff';
  static const wifi = '/more/settings/wifi';
}

const _outsideShell = {Routes.splash, Routes.signIn, Routes.pair};

/// The redirect rule (master prompt 12.1). Pure so it can be tested.
/// Deviation: Wi-Fi help stays reachable while pairing, because the
/// pairing screen links to it.
String? redirectFor(SessionStatus status, String location) => switch (status) {
  SessionStatus.unknown => location == Routes.splash ? null : Routes.splash,
  SessionStatus.signedOut => location == Routes.signIn ? null : Routes.signIn,
  SessionStatus.signedInNoBoard =>
    location == Routes.pair || location == Routes.wifi ? null : Routes.pair,
  SessionStatus.ready =>
    _outsideShell.contains(location) ? Routes.dashboard : null,
};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<SessionStatus>(
    ref.read(sessionProvider).status,
  );
  ref.listen(sessionProvider, (_, next) => refresh.value = next.status);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(sessionProvider).status, state.matchedLocation),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInPage()),
      GoRoute(path: Routes.pair, builder: (_, _) => const PairPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dashboard,
                builder: (_, _) => const DashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.sockets,
                builder: (_, _) => const SocketsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.history,
                builder: (_, _) => const HistoryPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.events,
                builder: (_, _) => const EventsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.more, builder: (_, _) => const MorePage()),
            ],
          ),
        ],
      ),
      GoRoute(path: Routes.timers, builder: (_, _) => const TimersPage()),
      GoRoute(
        path: Routes.socketDetailPattern,
        builder: (_, state) {
          final parsed = int.tryParse(state.pathParameters['number'] ?? '');
          final socket =
              (parsed == null ? null : SocketNumber.tryFrom(parsed)) ??
              SocketNumber.one;
          return SocketDetailPage(socketNumber: socket);
        },
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsPage()),
      GoRoute(path: Routes.tariff, builder: (_, _) => const TariffEditorPage()),
      GoRoute(path: Routes.wifi, builder: (_, _) => const WifiHelpPage()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
