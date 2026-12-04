import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/core/failure.dart';
import 'package:sebiot/core/result.dart';
import 'package:sebiot/data/dto/dtos.dart';
import 'package:sebiot/data/local/secure_token_store.dart';
import 'package:sebiot/data/mappers/dto_mappers.dart';
import 'package:sebiot/data/remote/api_client.dart';
import 'package:sebiot/data/remote/live_channel.dart';
import 'package:sebiot/data/remote/token_interceptor.dart';
import 'package:sebiot/data/repositories/command_repository_impl.dart';
import 'package:sebiot/domain/entities/board.dart';
import 'package:sebiot/domain/entities/command.dart';
import 'package:sebiot/domain/entities/schedule.dart';
import 'package:sebiot/domain/entities/socket_unit.dart';
import 'package:sebiot/domain/value_objects/command_id.dart';
import 'package:sebiot/domain/value_objects/socket_number.dart';

/// Minimal stub [HttpClientAdapter] for deterministic Dio unit tests.
final class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  group('U-11 DTO round-trip and mapping', () {
    test('U-11 every section 11.2 fixture round-trips JSON and maps cleanly', () {
      final boardJson = {
        'id': 'brd_01',
        'name': 'Living room board',
        'reachable': true,
        'lastSeen': '2026-12-04T14:05:12.000Z',
        'mainsPresent': true,
        'policy': 1,
      };
      final board = DtoMappers.boardFromDto(BoardDto.fromJson(boardJson));
      expect(board.id, 'brd_01');
      expect(board.policy, RestorationPolicy.restorePrevious);
      expect(DtoMappers.boardToDto(board).toJson(), boardJson);

      final socketJson = {
        'number': 1,
        'name': 'Fridge',
        'state': 'on',
        'confirmedAt': '2026-12-04T13:58:03.000Z',
      };
      final socket = DtoMappers.socketFromDto(SocketDto.fromJson(socketJson));
      expect(socket.confirmed, SwitchState.on);
      expect(DtoMappers.socketToDto(socket).toJson(), socketJson);

      final readingJson = {
        'timestamp': '2026-12-04T14:05:12.000Z',
        'vrms': 231.4,
        'irms': 5.36,
        'activePowerW': 1240.0,
        'totalWattHours': 184220,
      };
      final reading = DtoMappers.readingFromDto(
        ReadingDto.fromJson(readingJson),
      );
      expect(reading.totalEnergy.value, 184220);
      expect(DtoMappers.readingToDto(reading).toJson(), readingJson);

      final eventJson = {
        'id': 'evt_8841',
        'outageStart': '2026-12-03T19:12:40.000Z',
        'restored': '2026-12-03T20:33:05.000Z',
        'bufferedOnBoard': true,
        'syncedAt': '2026-12-03T20:33:41.000Z',
      };
      final event = DtoMappers.eventFromDto(EventDto.fromJson(eventJson));
      expect(event.bufferedOnBoard, isTrue);
      expect(DtoMappers.eventToDto(event).toJson(), eventJson);

      final scheduleJson = {
        'id': 'sch_12',
        'socket': 2,
        'days': ['mon', 'tue'],
        'onAt': '18:00',
        'offAt': '22:30',
        'enabled': true,
        'confirmed': true,
      };
      final schedule = DtoMappers.scheduleFromDto(
        ScheduleDto.fromJson(scheduleJson),
      );
      expect(schedule.days, {Weekday.mon, Weekday.tue});
      expect(DtoMappers.scheduleToDto(schedule).toJson(), scheduleJson);

      final tariffJson = {
        'name': 'Residential',
        'setAt': '2026-12-01T09:00:00.000Z',
        'blocks': [
          {'upToWh': 50000, 'rateMicroCedisPerKwh': 1000000},
          {'upToWh': null, 'rateMicroCedisPerKwh': 1800000},
        ],
      };
      final tariff = DtoMappers.tariffFromDto(TariffDto.fromJson(tariffJson));
      expect(tariff.blocks.length, 2);
      expect(DtoMappers.tariffToDto(tariff).toJson(), tariffJson);
    });
  });

  group('U-12 TokenInterceptor', () {
    test('U-12 single-flight refresh for concurrent 401s retries once', () async {
      final store = MemoryTokenStore();
      await store.write(
        StoredTokens(
          accessToken: 'stale_tok',
          refreshToken: 'ref_1',
          expiresAtUtc: DateTime.utc(2026, 12, 4),
        ),
      );

      var refreshCalls = 0;
      var expiredCalls = 0;
      final adapter = _StubAdapter((opts) async {
        final auth = opts.headers['Authorization'] as String?;
        if (auth == 'Bearer fresh_tok') {
          return _jsonResponse({'ok': true});
        }
        return _jsonResponse({'error': {'code': 'unauthorised'}}, status: 401);
      });

      final retryDio = Dio(BaseOptions(baseUrl: 'https://example.test/v1'))
        ..httpClientAdapter = adapter;
      final apiDio = Dio(BaseOptions(baseUrl: 'https://example.test/v1'))
        ..httpClientAdapter = adapter;
      apiDio.interceptors.add(
        TokenInterceptor(
          tokenStore: store,
          retryDio: retryDio,
          refreshAccessToken: () async {
            refreshCalls++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return 'fresh_tok';
          },
          onSessionExpired: () async => expiredCalls++,
        ),
      );

      final results = await Future.wait([
        apiDio.get<Object?>('/board'),
        apiDio.get<Object?>('/board/sockets'),
      ]);
      expect(refreshCalls, 1, reason: 'concurrent 401s share one refresh');
      expect(expiredCalls, 0);
      expect(results.every((r) => r.statusCode == 200), isTrue);
    });

    test('U-12 signs out when refresh fails', () async {
      final store = MemoryTokenStore();
      await store.write(
        StoredTokens(
          accessToken: 'stale_tok',
          refreshToken: 'ref_1',
          expiresAtUtc: DateTime.utc(2026, 12, 4),
        ),
      );
      var expiredCalls = 0;
      final adapter = _StubAdapter(
        (_) async =>
            _jsonResponse({'error': {'code': 'unauthorised'}}, status: 401),
      );
      final retryDio = Dio(BaseOptions(baseUrl: 'https://example.test/v1'))
        ..httpClientAdapter = adapter;
      final apiDio = Dio(BaseOptions(baseUrl: 'https://example.test/v1'))
        ..httpClientAdapter = adapter;
      apiDio.interceptors.add(
        TokenInterceptor(
          tokenStore: store,
          retryDio: retryDio,
          refreshAccessToken: () async => null,
          onSessionExpired: () async => expiredCalls++,
        ),
      );

      await expectLater(apiDio.get<Object?>('/board'), throwsA(isA<DioException>()));
      expect(expiredCalls, 1);
    });
  });

  group('U-13 CommandRepositoryImpl.execute', () {
    Command cmd(String id) => Command(
      id: CommandId(id),
      payload: const SwitchSocketCommand(socket: SocketNumber.two, on: true),
      createdAtUtc: DateTime.utc(2026, 12, 4, 14, 0),
    );

    test('U-13 acknowledges over live channel and never retries POST', () async {
      var postCount = 0;
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/v1'))
        ..httpClientAdapter = _StubAdapter((opts) async {
          if (opts.method == 'POST') postCount++;
          return _jsonResponse({'id': 'cmd_1', 'status': 'queued'}, status: 202);
        });
      final results = StreamController<CommandResultDto>.broadcast();
      final repo = CommandRepositoryImpl(
        api: ApiClient(dio, retryDelays: const []),
        commandResults: results.stream,
        isLiveConnected: () => true,
      );

      final fut = repo.execute(cmd('cmd_1'), timeout: const Duration(seconds: 2));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      results.add(
        const CommandResultDto(
          id: 'cmd_1',
          status: 'acknowledged',
          confirmedAt: '2026-12-04T14:00:01Z',
        ),
      );

      final res = await fut;
      expect(res, isA<Ok<Acknowledged>>());
      expect(postCount, 1);
      await results.close();
    });

    test('U-13 falls back to polling when live channel is down', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/v1'))
        ..httpClientAdapter = _StubAdapter((opts) async {
          if (opts.method == 'POST') {
            return _jsonResponse({'id': 'cmd_2', 'status': 'queued'}, status: 202);
          }
          return _jsonResponse({
            'id': 'cmd_2',
            'status': 'rejected',
            'code': 'socket_fault',
          });
        });
      final results = StreamController<CommandResultDto>.broadcast();
      final repo = CommandRepositoryImpl(
        api: ApiClient(dio, retryDelays: const []),
        commandResults: results.stream,
        isLiveConnected: () => false,
        pollInterval: const Duration(milliseconds: 20),
      );

      final res = await repo.execute(
        cmd('cmd_2'),
        timeout: const Duration(seconds: 1),
      );
      expect(res.failureOrNull, isA<RejectedFailure>());
      expect((res.failureOrNull! as RejectedFailure).code, 'socket_fault');
      await results.close();
    });

    test('U-13 maps expired and timeout to TimeoutFailure', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/v1'))
        ..httpClientAdapter = _StubAdapter(
          (_) async =>
              _jsonResponse({'id': 'cmd_3', 'status': 'queued'}, status: 202),
        );
      final results = StreamController<CommandResultDto>.broadcast();
      final repo = CommandRepositoryImpl(
        api: ApiClient(dio, retryDelays: const []),
        commandResults: results.stream,
        isLiveConnected: () => true,
      );

      final res = await repo.execute(
        cmd('cmd_3'),
        timeout: const Duration(milliseconds: 40),
      );
      expect(res.failureOrNull, isA<TimeoutFailure>());
      await results.close();
    });
  });

  group('U-14 LiveChannel backoff schedule', () {
    test('U-14 follows 1, 2, 4, 8, 16, 30 s within +/- 20% jitter', () {
      const expected = [1, 2, 4, 8, 16, 30, 30];
      for (var i = 0; i < expected.length; i++) {
        final low = LiveChannel.backoffFor(i, jitterSample: 0.0);
        final mid = LiveChannel.backoffFor(i, jitterSample: 0.5);
        final high = LiveChannel.backoffFor(i, jitterSample: 1.0);
        expect(mid.inMilliseconds, expected[i] * 1000);
        expect(low.inMilliseconds, (expected[i] * 800));
        expect(high.inMilliseconds, (expected[i] * 1200));
      }
    });
  });
}
