import '../../core/failure.dart';
import '../../core/result.dart';
import '../../domain/entities/board.dart';
import '../../domain/entities/tariff.dart';
import '../../domain/repositories/settings_repository.dart';
import '../dto/dtos.dart';
import '../local/local_cache_store.dart';
import '../mappers/dto_mappers.dart';
import '../remote/api_client.dart';

/// Production [SettingsRepository] reading tariff and restoration policy from
/// `/settings` with offline cache fallback.
final class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._api, this._cache);

  final ApiClient _api;
  final LocalCacheStore _cache;

  static const _kSettings = 'settings';

  Future<Result<Map<String, Object?>>> _fetchSettings() async {
    final res = await _api.get<Map<String, Object?>>(
      '/settings',
      parse: (data, _) => data! as Map<String, Object?>,
    );
    switch (res) {
      case Ok(:final value):
        await _cache.putJson(_kSettings, value);
        return Ok(value);
      case Err(failure: UnauthorisedFailure()):
        return res;
      case Err():
        final cached = await _cache.getJson(_kSettings);
        if (cached?.json case final Map<String, Object?> map) {
          return Ok(map);
        }
        return res;
    }
  }

  @override
  Future<Result<Tariff?>> getTariff() async {
    final res = await _fetchSettings();
    return switch (res) {
      Ok(:final value) => () {
        final raw = value['tariff'];
        if (raw == null) return const Ok<Tariff?>(null);
        try {
          return Ok<Tariff?>(
            DtoMappers.tariffFromDto(
              TariffDto.fromJson(raw as Map<String, Object?>),
            ),
          );
        } catch (e) {
          return Err<Tariff?>(UnknownFailure('malformed tariff: $e'));
        }
      }(),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<RestorationPolicy>> getPolicy() async {
    final res = await _fetchSettings();
    return switch (res) {
      Ok(:final value) => Ok(
        (value['policy'] as num?)?.toInt() == 2
            ? RestorationPolicy.keepOff
            : RestorationPolicy.restorePrevious,
      ),
      Err(:final failure) => Err(failure),
    };
  }
}
