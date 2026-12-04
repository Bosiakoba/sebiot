import '../../core/failure.dart';
import '../../core/result.dart';
import '../../domain/entities/board.dart';
import '../../domain/entities/socket_unit.dart';
import '../../domain/repositories/board_repository.dart';
import '../dto/dtos.dart';
import '../local/local_cache_store.dart';
import '../mappers/dto_mappers.dart';
import '../remote/api_client.dart';

/// Production [BoardRepository] backed by Cloudflare Workers + D1 + local cache.
final class BoardRepositoryImpl implements BoardRepository {
  BoardRepositoryImpl(this._api, this._cache);

  final ApiClient _api;
  final LocalCacheStore _cache;

  static const _kBoard = 'board';
  static const _kSockets = 'sockets';

  @override
  Future<Result<Board>> pair({required String pairingCode}) async {
    final res = await _api.post<Board>(
      '/board/pair',
      data: {'pairingCode': pairingCode},
      parse: (data, _) => DtoMappers.boardFromDto(
        BoardDto.fromJson(data! as Map<String, Object?>),
      ),
    );
    if (res case Ok(:final value)) {
      await _cache.putJson(_kBoard, DtoMappers.boardToDto(value).toJson());
    }
    return res;
  }

  @override
  Future<Result<Board?>> getBoard() async {
    final res = await _api.get<Board?>(
      '/board',
      parse: (data, status) {
        if (status == 204 || data == null) return null;
        return DtoMappers.boardFromDto(
          BoardDto.fromJson(data as Map<String, Object?>),
        );
      },
    );
    switch (res) {
      case Ok(:final value):
        if (value != null) {
          await _cache.putJson(_kBoard, DtoMappers.boardToDto(value).toJson());
        }
        return Ok(value);
      case Err(failure: NotFoundFailure()):
        return const Ok(null);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(_kBoard);
        if (cached?.json case final Map<String, Object?> map) {
          return Ok(DtoMappers.boardFromDto(BoardDto.fromJson(map)));
        }
        return res;
    }
  }

  @override
  Future<Result<List<SocketUnit>>> getSockets() async {
    final res = await _api.get<List<SocketUnit>>(
      '/board/sockets',
      parse: (data, _) {
        final map = data! as Map<String, Object?>;
        final list = map['sockets']! as List<Object?>;
        return [
          for (final item in list)
            DtoMappers.socketFromDto(
              SocketDto.fromJson(item! as Map<String, Object?>),
            ),
        ];
      },
    );
    switch (res) {
      case Ok(:final value):
        await _cache.putJson(_kSockets, [
          for (final s in value) DtoMappers.socketToDto(s).toJson(),
        ]);
        return Ok(value);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(_kSockets);
        if (cached?.json case final List<Object?> list) {
          return Ok([
            for (final item in list)
              DtoMappers.socketFromDto(
                SocketDto.fromJson(item! as Map<String, Object?>),
              ),
          ]);
        }
        return res;
    }
  }

  @override
  Future<Result<void>> unpair() async {
    final res = await _api.delete('/board');
    if (res is Ok<void>) {
      await _cache.clear();
    }
    return res;
  }
}
