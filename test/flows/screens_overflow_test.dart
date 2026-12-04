import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebiot/app/strings.dart';

import '../support/app_harness.dart';

/// W-07: every screen at 360 × 800 with text at 130%, in both themes.
/// Any overflow is reported as a FlutterError and fails the test.
void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'W-07 all screens fit at 360 dp, text 1.3, ${brightness.name}',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final backend = await pumpApp(tester, textScale: 1.3);

        expect(find.text(DashboardStrings.powerNow), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await settle(tester);

        // Open the single-socket control screen and rename bottom sheet.
        await tester.tap(find.text('Socket 2'));
        await settle(tester);
        expect(find.text(SocketStrings.powerControl), findsOneWidget);
        await tester.tap(find.byTooltip(SocketStrings.renameTitle));
        await settle(tester);
        expect(find.text(SocketStrings.renameTitle), findsOneWidget);
        await tester.tap(find.text(CommonStrings.cancel));
        await settle(tester);
        await tester.tap(find.byTooltip(SocketStrings.back));
        await settle(tester);

        await goTab(tester, CommonStrings.navSockets);
        expect(find.text(SocketStrings.caption), findsOneWidget);
        await tester.tap(find.byType(Switch).at(1));
        await tester.pump(const Duration(milliseconds: 100));
        await settle(tester, const Duration(seconds: 1));

        await goTab(tester, CommonStrings.navHistory);
        for (final range in [
          HistoryStrings.day,
          HistoryStrings.week,
          HistoryStrings.month,
        ]) {
          await tester.tap(find.text(range));
          await settle(tester);
        }
        await tester.tap(find.text(HistoryStrings.cost));
        await settle(tester);
        await tester.drag(find.byType(ListView).first, const Offset(0, -800));
        await settle(tester);

        await goTab(tester, CommonStrings.navEvents);
        expect(find.text(EventStrings.title), findsOneWidget);

        await goTab(tester, CommonStrings.navMore);
        await tester.tap(find.text(CommonStrings.timersAndSchedules));
        await settle(tester);
        await tester.tap(find.text(TimerStrings.setTimer).first);
        await settle(tester);
        await tester.tap(find.text(TimerStrings.custom));
        await settle(tester);
        await tester.tap(find.text(TimerStrings.startTimer));
        await settle(tester, const Duration(seconds: 1));
        expect(find.textContaining('Turns off in'), findsOneWidget);
        await tester.tap(find.text(TimerStrings.schedulesTab));
        await settle(tester);
        expect(find.text(TimerStrings.emptyTitle), findsOneWidget);
        await tester.tap(find.text(TimerStrings.addSchedule));
        await settle(tester);
        await tester.tap(find.text(TimerStrings.saveSchedule));
        await settle(tester);
        expect(find.text(TimerStrings.noDays), findsOneWidget);
        await tester.tap(find.text(TimerStrings.everyDay));
        await settle(tester);
        await tester.tap(find.text(TimerStrings.saveSchedule));
        await settle(tester, const Duration(seconds: 1));
        expect(find.text(TimerStrings.savedOnBoard), findsOneWidget);
        await tester.pageBack();
        await settle(tester);

        await tester.tap(find.text(CommonStrings.settingsAndPolicy));
        await settle(tester);
        await tester.ensureVisible(find.text(SettingsStrings.policy2));
        await settle(tester);
        await tester.tap(find.text(SettingsStrings.policy2));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text(CommonStrings.pending), findsOneWidget);
        await settle(tester, const Duration(seconds: 1));
        await tester.ensureVisible(find.text(SettingsStrings.editTariff));
        await settle(tester);
        await tester.tap(find.text(SettingsStrings.editTariff));
        await settle(tester);
        expect(find.text(SettingsStrings.blocksMode), findsOneWidget);
        await tester.pageBack();
        await settle(tester);
        await tester.drag(find.byType(ListView), const Offset(0, 3000));
        await settle(tester);
        await tester.tap(find.text(SettingsStrings.wifiSetup));
        await settle(tester);
        expect(find.text(SettingsStrings.wifiIntro), findsOneWidget);
        await finish(tester, backend);
      },
    );
  }

  testWidgets('W-07 sign-in and pairing fit at 360 dp, text 1.3', (
    tester,
  ) async {
    final backend = await pumpApp(
      tester,
      signedIn: false,
      paired: false,
      textScale: 1.3,
    );
    expect(find.text(AuthStrings.signIn), findsWidgets);
    await tester.enterText(find.byType(TextFormField).at(0), 'a@b.gh');
    await tester.enterText(find.byType(TextFormField).at(1), 'demo1234');
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.signIn));
    await settle(tester);
    expect(find.text(AuthStrings.pairTitle), findsOneWidget);
    await finish(tester, backend);
  });

  testWidgets('W-06 G: empty scenario shows every empty state', (tester) async {
    final backend = await pumpApp(tester, seeded: false);
    expect(find.text(DashboardStrings.noReadingYet), findsWidgets);
    expect(find.text(DashboardStrings.setYourTariff), findsOneWidget);
    await goTab(tester, CommonStrings.navHistory);
    expect(find.text(HistoryStrings.emptyTitle), findsOneWidget);
    await goTab(tester, CommonStrings.navEvents);
    expect(find.text(EventStrings.emptyTitle), findsOneWidget);
    await finish(tester, backend);
  });
}
