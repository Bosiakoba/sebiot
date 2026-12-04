import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebiot/app/app.dart';
import 'package:sebiot/app/bootstrap.dart';
import 'package:sebiot/data/fake/fake_backend.dart';

/// Pumps the whole app on the simulator at 360 × 800 dp.
Future<FakeBackend> pumpApp(
  WidgetTester tester, {
  bool signedIn = true,
  bool paired = true,
  double textScale = 1.0,
  Duration ackDelay = const Duration(milliseconds: 600),
  bool seeded = true,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final backend = FakeBackend(
    signedIn: signedIn,
    paired: paired,
    latency: Duration.zero,
    ackDelay: ackDelay,
    random: Random(1),
    seeded: seeded,
  );
  await tester.pumpWidget(
    buildScope(overrides: devOverrides(backend), child: const SebApp()),
  );
  await settle(tester);
  return backend;
}

/// Advances time in small steps (spinners never "settle").
Future<void> settle(
  WidgetTester tester, [
  Duration total = const Duration(milliseconds: 900),
]) async {
  const step = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < total; t += step) {
    await tester.pump(step);
  }
}

/// Unmounts the app and stops the simulator so no timer outlives the test.
Future<void> finish(WidgetTester tester, FakeBackend backend) async {
  await tester.pumpWidget(const SizedBox());
  backend.dispose();
  await tester.pump(const Duration(seconds: 1));
}

/// Taps a bottom-navigation destination by its label.
Future<void> goTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await settle(tester);
}
