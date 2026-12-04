import '../../core/result.dart';
import '../../domain/repositories/push_repository.dart';
import '../local/local_cache_store.dart';
import '../remote/api_client.dart';

/// Production [PushRepository] persisting notification consent and registering
/// device tokens with `/push/register` when an FCM token provider is attached.
final class PushRepositoryImpl implements PushRepository {
  PushRepositoryImpl(
    this._api,
    this._cache, {
    this._getDeviceToken,
    this._platform = 'android',
  });

  final ApiClient _api;
  final LocalCacheStore _cache;
  final Future<String?> Function()? _getDeviceToken;
  final String _platform;

  static const _kPushAllowed = 'push_allowed';

  @override
  Future<Result<bool?>> permissionDecided() async {
    final entry = await _cache.getJson(_kPushAllowed);
    final v = entry?.json;
    return Ok(v is bool ? v : null);
  }

  @override
  Future<Result<bool>> requestPermission() async {
    await _cache.putJson(_kPushAllowed, true);
    return const Ok(true);
  }

  @override
  Future<Result<void>> declinePermission() async {
    await _cache.putJson(_kPushAllowed, false);
    return const Ok(null);
  }

  @override
  Future<Result<void>> registerDevice() async {
    final token = await _getDeviceToken?.call();
    if (token == null || token.isEmpty) return const Ok(null);
    return _api.post<void>(
      '/push/register',
      data: {'token': token, 'platform': _platform},
      parse: (_, _) {},
    );
  }

  @override
  Stream<String> watchOpenedEventIds() => const Stream.empty();
}
