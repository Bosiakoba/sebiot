import '../../core/failure.dart';
import '../../core/result.dart';
import '../../domain/entities/schedule.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../dto/dtos.dart';
import '../local/local_cache_store.dart';
import '../mappers/dto_mappers.dart';
import '../remote/api_client.dart';

/// Production [ScheduleRepository] backed by Cloudflare Workers + cache.
final class ScheduleRepositoryImpl implements ScheduleRepository {
  ScheduleRepositoryImpl(this._api, this._cache);

  final ApiClient _api;
  final LocalCacheStore _cache;

  static const _kSchedules = 'schedules';
  static const _kCountdowns = 'countdowns';

  @override
  Future<Result<List<Schedule>>> list() async {
    final res = await _api.get<List<Schedule>>(
      '/schedules',
      parse: (data, _) {
        final map = data! as Map<String, Object?>;
        final list = map['schedules']! as List<Object?>;
        return [
          for (final item in list)
            DtoMappers.scheduleFromDto(
              ScheduleDto.fromJson(item! as Map<String, Object?>),
            ),
        ];
      },
    );
    switch (res) {
      case Ok(:final value):
        await _cache.putJson(_kSchedules, [
          for (final s in value) DtoMappers.scheduleToDto(s).toJson(),
        ]);
        return Ok(value);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(_kSchedules);
        if (cached?.json case final List<Object?> list) {
          return Ok([
            for (final item in list)
              DtoMappers.scheduleFromDto(
                ScheduleDto.fromJson(item! as Map<String, Object?>),
              ),
          ]);
        }
        return res;
    }
  }

  @override
  Future<Result<List<Countdown>>> countdowns() async {
    final res = await _api.get<List<Countdown>>(
      '/countdowns',
      parse: (data, _) {
        final map = data! as Map<String, Object?>;
        final list = map['countdowns']! as List<Object?>;
        return [
          for (final item in list)
            DtoMappers.countdownFromDto(
              CountdownDto.fromJson(item! as Map<String, Object?>),
            ),
        ];
      },
    );
    switch (res) {
      case Ok(:final value):
        await _cache.putJson(_kCountdowns, [
          for (final c in value) DtoMappers.countdownToDto(c).toJson(),
        ]);
        return Ok(value);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(_kCountdowns);
        if (cached?.json case final List<Object?> list) {
          return Ok([
            for (final item in list)
              DtoMappers.countdownFromDto(
                CountdownDto.fromJson(item! as Map<String, Object?>),
              ),
          ]);
        }
        return res;
    }
  }
}
