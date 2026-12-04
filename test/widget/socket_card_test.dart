import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebiot/app/strings.dart';
import 'package:sebiot/core/failure.dart';
import 'package:sebiot/domain/entities/socket_unit.dart';
import 'package:sebiot/domain/value_objects/command_id.dart';
import 'package:sebiot/domain/value_objects/socket_number.dart';
import 'package:sebiot/features/shared/application/command_sync_controller.dart';
import 'package:sebiot/features/sockets/application/sockets_controller.dart';
import 'package:sebiot/features/sockets/presentation/socket_card.dart';

import '../support/themed.dart';

final _at = DateTime.utc(2026, 12, 4, 14, 5);

SocketRow _row(
  SwitchState state, {
  ItemSync sync = const SyncIdle(),
  bool? target,
}) => SocketRow(
  socket: SocketUnit(
    number: SocketNumber.two,
    name: 'Kettle',
    confirmed: state,
    lastConfirmedUtc: state == SwitchState.unknown ? null : _at,
  ),
  sync: sync,
  nameSync: const SyncIdle(),
  pendingTarget: target,
);

Future<Switch> _pump(WidgetTester t, SocketRow row, {bool live = true}) async {
  await pumpThemed(
    t,
    SocketCard(
      row: row,
      live: live,
      onToggle: (_) {},
      onRename: () {},
      onDismiss: () {},
    ),
  );
  return t.widget<Switch>(find.byType(Switch));
}

void main() {
  group('W-01 socket card', () {
    testWidgets('W-01 confirmed on', (t) async {
      final s = await _pump(t, _row(SwitchState.on));
      expect(find.text('On · Confirmed 14:05'), findsOneWidget);
      expect(s.value, isTrue);
      expect(s.onChanged, isNotNull);
      expect(
        find.bySemanticsLabel('Socket 2, Kettle, on, confirmed'),
        findsOneWidget,
      );
    });

    testWidgets('W-01 confirmed off', (t) async {
      final s = await _pump(t, _row(SwitchState.off));
      expect(find.text('Off · Confirmed 14:05'), findsOneWidget);
      expect(s.value, isFalse);
    });

    testWidgets('W-01 pending shows spinner and keeps the confirmed position', (
      t,
    ) async {
      final s = await _pump(
        t,
        _row(
          SwitchState.off,
          sync: SyncPending(const CommandId('c'), _at),
          target: true,
        ),
      );
      expect(find.text(SocketStrings.switchingOn), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(s.value, isFalse, reason: 'shows confirmed, not requested');
      expect(s.onChanged, isNull, reason: 'disabled while pending');
      expect(
        find.bySemanticsLabel('Socket 2, Kettle, off, pending'),
        findsOneWidget,
      );
    });

    testWidgets('W-01 failed shows the message and Dismiss', (t) async {
      await _pump(
        t,
        _row(
          SwitchState.on,
          sync: const SyncFailed(RejectedFailure('x', 'socket_fault')),
        ),
      );
      expect(find.text(FailureMessages.socketFault), findsOneWidget);
      expect(find.text(CommonStrings.dismiss), findsOneWidget);
      expect(
        find.bySemanticsLabel('Socket 2, Kettle, on, failed'),
        findsOneWidget,
      );
    });

    testWidgets('W-01 offline disables the switch', (t) async {
      final s = await _pump(t, _row(SwitchState.on), live: false);
      expect(s.onChanged, isNull);
      expect(
        find.bySemanticsLabel('Socket 2, Kettle, on, offline'),
        findsOneWidget,
      );
    });

    testWidgets('W-01 unknown', (t) async {
      final s = await _pump(t, _row(SwitchState.unknown));
      expect(find.text(SocketStrings.stateUnknown), findsOneWidget);
      expect(s.value, isFalse);
    });
  });
}
