import '../../core/failure.dart';
import '../../core/result.dart';
import '../../domain/entities/reading.dart';
import '../../domain/repositories/reading_repository.dart';
import '../../domain/value_objects/watt_hours.dart';
import '../dto/dtos.dart';
import '../local/local_cache_store.dart';
import '../mappers/dto_mappers.dart';
import '../remote/api_client.dart';

/// Production [ReadingRepository] backed by Cloudflare Workers + D1 + cache.
final class ReadingRepositoryImpl implements ReadingRepository {
  ReadingRepositoryImpl(this._api, this._cache);

  final ApiClient _api;
  final LocalCacheStore _cache;

  static const _kLatest = 'latest_reading';

  @override
  Future<Result<Reading?>> latest() async {
    final res = await _api.get<Reading?>(
      '/readings/latest',
      parse: (data, status) {
        if (status == 204 || data == null) return null;
        return DtoMappers.readingFromDto(
          ReadingDto.fromJson(data as Map<String, Object?>),
        );
      },
    );
    switch (res) {
      case Ok(:final value):
        if (value != null) {
          await _cache.putJson(
            _kLatest,
            DtoMappers.readingToDto(value).toJson(),
          );
        }
        return Ok(value);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(_kLatest);
        if (cached?.json case final Map<String, Object?> map) {
          return Ok(DtoMappers.readingFromDto(ReadingDto.fromJson(map)));
        }
        return res;
    }
  }

  @override
  Future<Result<WattHours>> energyBetween({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async {
    final key = 'energy_${fromUtc.toIso8601String()}_${toUtc.toIso8601String()}';
    final res = await _api.get<WattHours>(
      '/readings/energy',
      queryParameters: {
        'from': fromUtc.toUtc().toIso8601String(),
        'to': toUtc.toUtc().toIso8601String(),
      },
      parse: (data, _) {
        final map = data! as Map<String, Object?>;
        return WattHours((map['wattHours']! as num).toInt());
      },
    );
    switch (res) {
      case Ok(:final value):
        await _cache.putJson(key, value.value);
        return Ok(value);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(key);
        if (cached?.json case final num wh) {
          return Ok(WattHours(wh.toInt()));
        }
        return res;
    }
  }

  @override
  Future<Result<List<ReadingBucket>>> history({
    required DateTime fromUtc,
    required DateTime toUtc,
    required BucketSize size,
  }) async {
    final key = 'history_${size.name}';
    final res = await _api.get<List<ReadingBucket>>(
      '/readings/history',
      queryParameters: {
        'from': fromUtc.toUtc().toIso8601String(),
        'to': toUtc.toUtc().toIso8601String(),
        'bucket': size.name,
      },
      parse: (data, _) {
        final map = data! as Map<String, Object?>;
        final list = map['buckets']! as List<Object?>;
        return [
          for (final item in list)
            DtoMappers.bucketFromDto(
              BucketDto.fromJson(item! as Map<String, Object?>),
            ),
        ];
      },
    );
    switch (res) {
      case Ok(:final value):
        await _cache.putJson(key, [
          for (final b in value) DtoMappers.bucketToDto(b).toJson(),
        ]);
        return Ok(value);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(key);
        if (cached?.json case final List<Object?> list) {
          return Ok([
            for (final item in list)
              DtoMappers.bucketFromDto(
                BucketDto.fromJson(item! as Map<String, Object?>),
              ),
          ]);
        }
        return res;
    }
  }
}
