import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebiot/app/strings.dart';

import '../support/app_harness.dart';

Switch _switch(WidgetTester t, int i) =>
    t.widget<Switch>(find.byType(Switch).at(i));

void main() {
  testWidgets('I-01 switch Socket 2: Pending, then Confirmed only on ack', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    await goTab(tester, CommonStrings.navSockets);
    expect(_switch(tester, 1).value, isTrue, reason: 'Socket 2 starts on');

    await tester.tap(find.byType(Switch).at(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(SocketStrings.switchingOff), findsOneWidget);
    expect(_switch(tester, 1).value, isTrue, reason: 'no optimistic update');
    expect(
      _switch(tester, 1).onChanged,
      isNull,
      reason: 'disabled while Pending',
    );
    expect(_switch(tester, 0).onChanged, isNotNull, reason: 'others usable');

    await settle(tester, const Duration(milliseconds: 700));
    expect(find.text(SocketStrings.switchingOff), findsNothing);
    expect(_switch(tester, 1).value, isFalse);
    expect(find.textContaining('Off · Confirmed'), findsWidgets);
    await finish(tester, backend);
  });

  testWidgets('I-02 a rejection leaves the confirmed state and shows why', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    await goTab(tester, CommonStrings.navSockets);
    backend.rejectNextCommand();
    await tester.tap(find.byType(Switch).at(1));
    await settle(tester, const Duration(milliseconds: 800));
    expect(find.text(FailureMessages.socketFault), findsOneWidget);
    expect(_switch(tester, 1).value, isTrue);
    await tester.tap(find.text(CommonStrings.dismiss));
    await settle(tester);
    expect(find.text(FailureMessages.socketFault), findsNothing);
    await finish(tester, backend);
  });

  testWidgets(
    'I-03 a timeout shows the timeout message, then the board state',
    (tester) async {
      final backend = await pumpApp(
        tester,
        ackDelay: const Duration(seconds: 12),
      );
      await goTab(tester, CommonStrings.navSockets);
      await tester.tap(find.byType(Switch).at(2)); // Socket 3 off → on
      await settle(tester, const Duration(seconds: 9));
      expect(find.text(SocketStrings.switchingOn), findsOneWidget);
      await settle(tester, const Duration(seconds: 2));
      expect(find.text(FailureMessages.timeout), findsOneWidget);
      expect(_switch(tester, 2).value, isFalse);
      // The board acts late (it may or may not have switched); the screen
      // then follows what the board reports.
      await settle(tester, const Duration(seconds: 2));
      expect(_switch(tester, 2).value, isTrue);
      await finish(tester, backend);
    },
  );

  testWidgets('I-04 board offline: switches disabled, banner, last known', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    backend.boardOnline = false;
    await settle(tester);
    await goTab(tester, CommonStrings.navSockets);
    expect(find.text(SocketStrings.offlineBanner), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      expect(_switch(tester, i).onChanged, isNull);
    }
    expect(find.text(CommonStrings.lastKnownChip), findsOneWidget);
    await finish(tester, backend);
  });

  testWidgets('I-04 service unreachable: banner with saved data age', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    backend.serviceReachable = false;
    await settle(tester);
    expect(find.textContaining("Can't reach the service."), findsOneWidget);
    expect(find.text(DashboardStrings.powerNow), findsOneWidget);
    await finish(tester, backend);
  });

  testWidgets(
    'Socket detail timer shows only valid target and live countdown',
    (tester) async {
      final backend = await pumpApp(tester);
      // Open Socket 3 (confirmed OFF) from the Dashboard grid.
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await settle(tester);
      await tester.tap(find.text('Socket 3'));
      await settle(tester);

      // Opening Set timer on an OFF socket shows only Turn on, not Turn off.
      await tester.tap(find.byTooltip(TimerStrings.setTimer));
      await settle(tester);
      expect(find.text(TimerStrings.turnOn), findsOneWidget);
      expect(find.text(TimerStrings.turnOff), findsNothing);

      // Custom timer accepts free-form numeric hours and minutes (e.g. 1h 7m).
      await tester.tap(find.text(TimerStrings.custom));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField).at(0), '1');
      await tester.enterText(find.byType(TextFormField).at(1), '7');
      await settle(tester);

      await tester.tap(find.text(TimerStrings.startTimer));
      await settle(tester, const Duration(seconds: 1));

      // Live ticking countdown appears on SocketDetailPage (hero + row).
      expect(find.textContaining('Turns on in 01:06'), findsWidgets);
      expect(find.text(TimerStrings.cancel), findsOneWidget);
      await finish(tester, backend);
    },
  );
}
