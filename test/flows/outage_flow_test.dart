import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebiot/app/strings.dart';
import 'package:sebiot/domain/entities/board.dart';
import 'package:sebiot/domain/entities/socket_unit.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('I-05 outage banner, ongoing event, restoration and policy 1', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    expect(find.text(DashboardStrings.mainsOffBanner), findsNothing);

    backend.startOutage();
    await settle(tester);
    expect(find.text(DashboardStrings.mainsOffBanner), findsOneWidget);
    expect(find.text(DashboardStrings.mainsOff), findsWidgets);
    // Sockets read as off during the outage.
    expect(find.text(CommonStrings.on), findsNothing);

    await goTab(tester, CommonStrings.navEvents);
    expect(find.text(EventStrings.outageOngoing), findsOneWidget);

    backend.restoreMains();
    await settle(tester, const Duration(seconds: 3)); // stability window
    expect(find.text(EventStrings.outageOngoing), findsNothing);
    expect(find.textContaining('Restored'), findsWidgets);

    // Policy 1 restores Sockets 1 and 2, which were on before the outage.
    expect(backend.board.states[1], SwitchState.on);
    expect(backend.board.states[2], SwitchState.on);
    expect(backend.board.states[3], SwitchState.off);
    await goTab(tester, CommonStrings.navDashboard);
    expect(find.text(DashboardStrings.mainsOffBanner), findsNothing);
    await finish(tester, backend);
  });

  testWidgets('I-05 policy 2 keeps every socket off after restoration', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    backend.board.policy = RestorationPolicy.keepOff;
    backend
      ..startOutage()
      ..restoreMains();
    await settle(tester, const Duration(seconds: 3));
    expect(backend.board.states.values, everyElement(SwitchState.off));
    await finish(tester, backend);
  });

  testWidgets('I-06 buffered events appear once with "Synced later"', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    await goTab(tester, CommonStrings.navEvents);
    final before = find.text(EventStrings.syncedLater).evaluate().length;

    backend.boardOnline = false;
    backend.addBufferedEvents();
    await settle(tester);
    expect(
      find.text(EventStrings.syncedLater).evaluate().length,
      before,
      reason: 'not delivered while the board is offline',
    );

    backend.boardOnline = true;
    await settle(tester);
    expect(find.text(EventStrings.syncedLater).evaluate().length, before + 2);

    // A pull to refresh merges the same events again: still no duplicates.
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await settle(tester, const Duration(seconds: 2));
    expect(find.text(EventStrings.syncedLater).evaluate().length, before + 2);
    await finish(tester, backend);
  });
}
