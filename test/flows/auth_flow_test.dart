import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebiot/app/strings.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('I-08 sign in, pair, then sign out', (tester) async {
    final backend = await pumpApp(tester, signedIn: false, paired: false);
    expect(find.text(AuthStrings.signInSubtitle), findsOneWidget);

    // Validation first.
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.signIn));
    await settle(tester);
    expect(find.text(AuthStrings.emailEmpty), findsOneWidget);
    expect(find.text(AuthStrings.passwordEmpty), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'owner');
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.signIn));
    await settle(tester);
    expect(find.text(AuthStrings.emailInvalid), findsOneWidget);

    // Wrong credentials.
    await tester.enterText(find.byType(TextFormField).at(0), 'owner@home.gh');
    await tester.enterText(find.byType(TextFormField).at(1), 'nope');
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.signIn));
    await settle(tester);
    expect(find.text(AuthStrings.wrongCredentials), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'demo1234');
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.signIn));
    await settle(tester);
    expect(find.text(AuthStrings.pairTitle), findsOneWidget);

    // Pairing: shape check, unknown code, then success.
    await tester.enterText(find.byType(TextFormField), 'ab1');
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.pairButton));
    await settle(tester);
    expect(find.text(AuthStrings.codeShape), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'unknown0');
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.pairButton));
    await settle(tester);
    expect(find.text(AuthStrings.codeUnknown), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'seb 4k2 9q');
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.pairButton));
    await settle(tester);
    expect(find.text(AuthStrings.notifyTitle), findsOneWidget);
    await tester.tap(find.text(AuthStrings.notifyNotNow));
    await settle(tester, const Duration(milliseconds: 500));
    expect(find.text(AuthStrings.setupTitle), findsOneWidget);
    await settle(tester, const Duration(milliseconds: 2000));
    expect(find.text(DashboardStrings.powerNow), findsOneWidget);

    // Sign out from Settings, behind a confirmation.
    await goTab(tester, CommonStrings.navMore);
    await tester.tap(find.text(CommonStrings.settingsAndPolicy));
    await settle(tester);
    await tester.ensureVisible(find.text(SettingsStrings.signOut));
    await settle(tester);
    await tester.tap(find.text(SettingsStrings.signOut));
    await settle(tester);
    expect(find.text(SettingsStrings.signOutTitle), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, SettingsStrings.signOut),
    );
    await settle(tester);
    expect(find.text(AuthStrings.signInSubtitle), findsOneWidget);
    expect(
      find.text(AuthStrings.sessionEnded),
      findsNothing,
      reason: 'the owner signed out; the session did not expire',
    );
    await finish(tester, backend);
  });

  testWidgets('I-09 session expiry returns to sign-in with the message', (
    tester,
  ) async {
    final backend = await pumpApp(tester);
    expect(find.text(DashboardStrings.powerNow), findsOneWidget);
    backend.expireSession();
    await settle(tester);
    expect(find.text(AuthStrings.signInSubtitle), findsOneWidget);
    expect(find.text(AuthStrings.sessionEnded), findsOneWidget);
    await finish(tester, backend);
  });

  testWidgets('Create account and password reset bottom sheet flow', (
    tester,
  ) async {
    final backend = await pumpApp(tester, signedIn: false, paired: false);

    // Open Forgot password bottom sheet and submit an email.
    await tester.tap(find.text(AuthStrings.forgotPassword));
    await settle(tester);
    expect(find.text(AuthStrings.resetPasswordTitle), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'new@home.gh');
    await tester.tap(find.text(AuthStrings.sendResetLink));
    await settle(tester);
    expect(find.text(AuthStrings.resetLinkSent), findsOneWidget);

    // Switch to Create account and register a new owner.
    await tester.tap(find.text(AuthStrings.createAccount));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'new@home.gh');
    await tester.enterText(find.byType(TextFormField).at(1), 'strongpass1');
    await tester.enterText(find.byType(TextFormField).at(2), 'strongpass1');
    await tester.tap(
      find.widgetWithText(FilledButton, AuthStrings.createAccount),
    );
    await settle(tester);
    expect(find.text(AuthStrings.pairTitle), findsOneWidget);
    await finish(tester, backend);
  });
}
