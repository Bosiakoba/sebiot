import 'dart:async';

import '../../core/clock.dart';
import '../../core/constants.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../../domain/entities/command.dart';
import '../../domain/repositories/command_repository.dart';
import '../dto/dtos.dart';
import '../mappers/dto_mappers.dart';
import '../remote/api_client.dart';

/// Production [CommandRepository] implementing Master Prompt 11.3 (U-13):
/// - Posts `/commands` once (never retries POST)
/// - Listens for `command_result` with matching id on the live channel
/// - Polls `GET /commands/{id}` every 1 s whenever the live channel is down
/// - Completes with [Acknowledged], [RejectedFailure], or [TimeoutFailure]
final class CommandRepositoryImpl implements CommandRepository {
  CommandRepositoryImpl({
    required this._api,
    required this._commandResults,
    required this._isLiveConnected,
    this._clock = const SystemClock(),
    this._pollInterval = kCommandPollInterval,
  });

  final ApiClient _api;
  final Stream<CommandResultDto> _commandResults;
  final bool Function() _isLiveConnected;
  final Clock _clock;
  final Duration _pollInterval;

  @override
  Future<Result<Acknowledged>> execute(
    Command command, {
    required Duration timeout,
  }) async {
    final completer = Completer<Result<Acknowledged>>();
    StreamSubscription<CommandResultDto>? sub;
    Timer? timeoutTimer;
    Timer? pollTimer;

    void finish(Result<Acknowledged> result) {
      if (completer.isCompleted) return;
      timeoutTimer?.cancel();
      pollTimer?.cancel();
      unawaited(sub?.cancel());
      completer.complete(result);
    }

    void handleResult(CommandResultDto dto) {
      if (dto.id != command.id.value) return;
      switch (dto.status) {
        case 'acknowledged':
          final at = dto.confirmedAt != null
              ? DateTime.parse(dto.confirmedAt!).toUtc()
              : _clock.nowUtc();
          finish(Ok(Acknowledged(at)));
        case 'rejected':
          finish(
            Err(RejectedFailure('board rejected', dto.code ?? 'refused')),
          );
        case 'expired':
          finish(const Err(TimeoutFailure('command expired')));
      }
    }

    // Subscribe before POST so fast WebSocket acks cannot race ahead.
    sub = _commandResults.listen(handleResult);

    final posted = await _api.post<void>(
      '/commands',
      data: DtoMappers.commandToJson(command),
      parse: (_, _) {},
    );
    if (posted case Err(:final failure)) {
      finish(Err(failure));
      return completer.future;
    }

    timeoutTimer = Timer(
      timeout,
      () => finish(const Err(TimeoutFailure('command ack timeout'))),
    );

    // Poll every second whenever the live socket is not connected.
    pollTimer = Timer.periodic(_pollInterval, (_) async {
      if (completer.isCompleted || _isLiveConnected()) return;
      final polled = await _api.get<CommandResultDto>(
        '/commands/${command.id.value}',
        parse: (data, _) =>
            CommandResultDto.fromJson(data! as Map<String, Object?>),
      );
      if (polled case Ok(:final value)) {
        handleResult(value);
      }
    });

    return completer.future;
  }
}
