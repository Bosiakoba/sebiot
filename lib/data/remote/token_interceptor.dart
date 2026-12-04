import 'dart:async';

import 'package:dio/dio.dart';

import '../local/secure_token_store.dart';

/// Attaches the Bearer access token to every request. On HTTP 401, takes a
/// single-flight lock, refreshes once via [refreshAccessToken], retries each
/// waiting request once, and triggers [onSessionExpired] if refresh fails
/// (master prompt 11.4, U-12).
final class TokenInterceptor extends Interceptor {
  TokenInterceptor({
    required this._tokenStore,
    required this._retryDio,
    required this._refreshAccessToken,
    required this._onSessionExpired,
  });

  static const _retriedKey = '_token_retried';

  final TokenStore _tokenStore;
  final Dio _retryDio;
  final Future<String?> Function() _refreshAccessToken;
  final Future<void> Function() _onSessionExpired;

  Completer<String?>? _refreshLock;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final stored = await _tokenStore.read();
    if (stored != null && !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer ${stored.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final alreadyRetried = err.requestOptions.extra[_retriedKey] == true;
    if (status != 401 || alreadyRetried) {
      handler.next(err);
      return;
    }

    final freshToken = await _singleFlightRefresh();
    if (freshToken == null) {
      await _onSessionExpired();
      handler.next(err);
      return;
    }

    final opts = err.requestOptions;
    opts.extra[_retriedKey] = true;
    opts.headers['Authorization'] = 'Bearer $freshToken';
    try {
      final response = await _retryDio.fetch<Object?>(opts);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      if (retryErr.response?.statusCode == 401) {
        await _onSessionExpired();
      }
      handler.next(retryErr);
    }
  }

  Future<String?> _singleFlightRefresh() async {
    final existing = _refreshLock;
    if (existing != null) return existing.future;
    final completer = Completer<String?>();
    _refreshLock = completer;
    try {
      final token = await _refreshAccessToken();
      completer.complete(token);
      return token;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshLock = null;
    }
  }
}
