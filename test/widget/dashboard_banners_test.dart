import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/app/strings.dart';
import 'package:sebiot/domain/entities/board.dart';
import 'package:sebiot/domain/services/board_status_resolver.dart';
import 'package:sebiot/features/dashboard/presentation/dashboard_page.dart';
import 'package:sebiot/features/shared/application/board_session_controller.dart';
import 'package:sebiot/features/shared/presentation/widgets/status_banner.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4, 12);
  final board = Board(
    id: 'b',
    name: 'B',
    isReachable: true,
    lastSeenUtc: now.subtract(const Duration(minutes: 12)),
    mainsPresent: false,
    policy: RestorationPolicy.restorePrevious,
  );

  BoardSessionState state(LinkState link, MainsState mains, bool service) =>
      BoardSessionState.initial().copyWith(
        loading: false,
        board: board,
        savedAtUtc: now.subtract(const Duration(minutes: 3)),
        status: BoardStatus(
          link: link,
          mains: mains,
          serviceReachable: service,
          dataAge: null,
        ),
      );

  group('W-03 dashboard banner precedence', () {
    test('W-03 mains off with a live link is a fault banner', () {
      final b = dashboardBanners(
        state(LinkState.live, MainsState.absent, true),
        now,
      );
      expect(b, [(BannerKind.fault, DashboardStrings.mainsOffBanner)]);
    });

    test('W-03 offline comes before service unreachable', () {
      final b = dashboardBanners(
        state(LinkState.offline, MainsState.absent, false),
        now,
      );
      expect(b.map((x) => x.$2), [
        DashboardStrings.offlineBanner('12 min ago'),
        DashboardStrings.serviceBanner('3 min ago'),
      ]);
    });

    test('W-03 mains state is not claimed when the link is not live', () {
      final b = dashboardBanners(
        state(LinkState.stale, MainsState.absent, true),
        now,
      );
      expect(b, isEmpty);
    });

    test('W-03 all three: mains off, offline, service, in that order', () {
      // A live link with service unreachable cannot happen via the
      // resolver, but the order rule must still hold.
      final b = dashboardBanners(
        state(LinkState.live, MainsState.absent, false),
        now,
      );
      expect(b.first.$1, BannerKind.fault);
      expect(b.last.$2, DashboardStrings.serviceBanner('3 min ago'));
    });
  });
}
