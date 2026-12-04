import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/core/failure.dart';
import 'package:sebiot/core/result.dart';
import 'package:sebiot/domain/entities/command.dart';
import 'package:sebiot/domain/value_objects/command_id.dart';
import 'package:sebiot/features/shared/application/board_session_controller.dart';
import 'package:sebiot/features/shared/application/command_sync_controller.dart';
import 'package:sebiot/features/shared/providers.dart';

import '../support/fixed_clock.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 4, 14);
  const key = 'socket:2';

  ProviderContainer container({bool live = true}) {
    final c = ProviderContainer(
      overrides: [
        linkLiveProvider.overrideWithValue(live),
        idGeneratorProvider.overrideWithValue(SequentialIds()),
        clockProvider.overrideWithValue(FixedClock(t0)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  CommandSyncController ctl(ProviderContainer c) =>
      c.read(commandSyncProvider.notifier);
  ItemSync item(ProviderContainer c) =>
      c.read(commandSyncProvider)[key] ?? const SyncIdle();

  group('U-07 command sync state machine', () {
    test('U-07 Idle + not live stays Idle and sends nothing', () async {
      final c = container(live: false);
      var sends = 0;
      final r = await ctl(c).run(key, (_) async {
        sends++;
        return Ok(Acknowledged(t0));
      });
      expect(sends, 0);
      expect(r!.failureOrNull, isA<BoardOfflineFailure>());
      expect(item(c), isA<SyncIdle>());
    });

    test('U-07 Idle → Pending → Confirmed → Idle after 1,500 ms', () {
      fakeAsync((async) {
        final c = container();
        final ack = Completer<Result<Acknowledged>>();
        CommandId? sentId;
        var confirmedCalls = 0;
        unawaited(
          ctl(c).run(key, (id) {
            sentId = id;
            return ack.future;
          }, onConfirmed: (_) => confirmedCalls++),
        );
        async.flushMicrotasks();
        final pending = item(c);
        expect(pending, isA<SyncPending>());
        expect((pending as SyncPending).id, sentId);
        expect(confirmedCalls, 0, reason: 'no optimistic update');

        ack.complete(Ok(Acknowledged(t0)));
        async.flushMicrotasks();
        expect(item(c), isA<SyncConfirmed>());
        expect(confirmedCalls, 1);

        async.elapse(const Duration(milliseconds: 1499));
        expect(item(c), isA<SyncConfirmed>());
        async.elapse(const Duration(milliseconds: 1));
        expect(item(c), isA<SyncIdle>());
      });
    });

    test('U-07 acting again while Pending sends nothing', () {
      fakeAsync((async) {
        final c = container();
        var sends = 0;
        final ack = Completer<Result<Acknowledged>>();
        Future<Result<Acknowledged>> send(CommandId _) {
          sends++;
          return ack.future;
        }

        unawaited(ctl(c).run(key, send));
        async.flushMicrotasks();
        Result<Acknowledged>? second = Ok(Acknowledged(t0));
        unawaited(ctl(c).run(key, send).then((r) => second = r));
        async.flushMicrotasks();
        expect(second, isNull);
        expect(sends, 1);
        ack.complete(Ok(Acknowledged(t0)));
        async.flushMicrotasks();
      });
    });

    test(
      'U-07 Pending + rejection → Failed; confirmed value untouched',
      () async {
        final c = container();
        var confirmedCalls = 0;
        await ctl(c).run(
          key,
          (_) async => const Err(RejectedFailure('x', 'socket_fault')),
          onConfirmed: (_) => confirmedCalls++,
        );
        final s = item(c);
        expect(s, isA<SyncFailed>());
        expect((s as SyncFailed).failure, isA<RejectedFailure>());
        expect(confirmedCalls, 0);
      },
    );

    test('U-07 Pending + timeout → Failed, refreshes exactly once', () async {
      final c = container();
      var refreshes = 0;
      var sends = 0;
      await ctl(c).run(key, (_) async {
        sends++;
        return const Err(TimeoutFailure('x'));
      }, onTimeout: () async => refreshes++);
      expect((item(c) as SyncFailed).failure, isA<TimeoutFailure>());
      expect(refreshes, 1);
      expect(sends, 1, reason: 'never retried automatically');
    });

    test('U-07 Pending + board offline → Failed', () async {
      final c = container();
      await ctl(c).run(key, (_) async => const Err(BoardOfflineFailure('x')));
      expect((item(c) as SyncFailed).failure, isA<BoardOfflineFailure>());
    });

    test(
      'U-07 Failed → dismiss → Idle; acting again uses a new command id',
      () async {
        final c = container();
        final ids = <CommandId>[];
        await ctl(c).run(key, (id) async {
          ids.add(id);
          return const Err(RejectedFailure('x', 'other'));
        });
        ctl(c).dismiss(key);
        expect(item(c), isA<SyncIdle>());
        await ctl(c).run(key, (id) async {
          ids.add(id);
          return Ok(Acknowledged(t0));
        });
        expect(ids, hasLength(2));
        expect(ids[0], isNot(ids[1]));
      },
    );

    test(
      'U-07 a validation failure returns to Idle (nothing was sent)',
      () async {
        final c = container();
        await ctl(c)
            .run(key, (_) async => const Err(ValidationFailure('name')));
        expect(item(c), isA<SyncIdle>());
      },
    );

    test('U-07 items are independent: one Pending does not block another', () {
      fakeAsync((async) {
        final c = container();
        final ack = Completer<Result<Acknowledged>>();
        unawaited(ctl(c).run('socket:1', (_) => ack.future));
        var otherSent = false;
        unawaited(
          ctl(c).run('socket:3', (_) async {
            otherSent = true;
            return Ok(Acknowledged(t0));
          }),
        );
        async.flushMicrotasks();
        expect(otherSent, isTrue);
        expect(c.read(commandSyncProvider)['socket:1'], isA<SyncPending>());
        ack.complete(Ok(Acknowledged(t0)));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 2));
      });
    });
  });
}
