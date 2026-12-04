import '../../core/constants.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../../domain/entities/power_event.dart';
import '../../domain/repositories/event_repository.dart';
import '../dto/dtos.dart';
import '../local/local_cache_store.dart';
import '../mappers/dto_mappers.dart';
import '../remote/api_client.dart';

/// Production [EventRepository] with offline cache merge (capped at 500 rows).
final class EventRepositoryImpl implements EventRepository {
  EventRepositoryImpl(this._api, this._cache);

  final ApiClient _api;
  final LocalCacheStore _cache;

  @override
  Future<Result<List<PowerEvent>>> list({
    DateTime? sinceUtc,
    int limit = kEventsShown,
  }) async {
    final res = await _api.get<List<PowerEvent>>(
      '/events',
      queryParameters: {
        if (sinceUtc != null) 'since': sinceUtc.toUtc().toIso8601String(),
        'limit': limit,
      },
      parse: (data, _) {
        final map = data! as Map<String, Object?>;
        final list = map['events']! as List<Object?>;
        return [
          for (final item in list)
            DtoMappers.eventFromDto(
              EventDto.fromJson(item! as Map<String, Object?>),
            ),
        ];
      },
    );
    switch (res) {
      case Ok(:final value):
        final merged = await _cache.mergeEvents(value);
        return Ok(merged.take(limit).toList());
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.listEvents(
          sinceUtc: sinceUtc,
          limit: limit,
        );
        if (cached.isNotEmpty) return Ok(cached);
        return res;
    }
  }
}
