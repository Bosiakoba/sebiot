import 'package:dio/dio.dart';

import '../../core/clock.dart';
import '../../core/constants.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../local/secure_token_store.dart';

/// Firebase Authentication Identity Toolkit REST client over TLS.
/// Produces official RS256 Firebase ID tokens verified by Cloudflare Workers.
final class FirebaseAuthClient {
  FirebaseAuthClient({
    required this._apiKey,
    Dio? dio,
    this._clock = const SystemClock(),
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: kHttpConnectTimeout,
               receiveTimeout: kHttpReceiveTimeout,
               headers: const {'Content-Type': 'application/json'},
             ),
           );

  final String _apiKey;
  final Clock _clock;
  final Dio _dio;

  static const _identityBase = 'https://identitytoolkit.googleapis.com/v1';
  static const _secureTokenBase = 'https://securetoken.googleapis.com/v1';

  Future<Result<StoredTokens>> signIn({
    required String email,
    required String password,
  }) => _authenticate(
    endpoint: '$_identityBase/accounts:signInWithPassword',
    email: email,
    password: password,
  );

  Future<Result<StoredTokens>> signUp({
    required String email,
    required String password,
  }) => _authenticate(
    endpoint: '$_identityBase/accounts:signUp',
    email: email,
    password: password,
  );

  Future<Result<void>> sendPasswordReset({required String email}) async {
    try {
      await _dio.post<Map<String, Object?>>(
        '$_identityBase/accounts:sendOobCode',
        queryParameters: {'key': _apiKey},
        data: {'requestType': 'PASSWORD_RESET', 'email': email},
      );
      return const Ok(null);
    } on DioException catch (e) {
      return Err(_mapError(e));
    } catch (e) {
      return Err(UnknownFailure(e.toString()));
    }
  }

  Future<Result<StoredTokens>> refresh(
    String refreshToken, {
    String? email,
  }) async {
    try {
      final res = await _dio.post<Map<String, Object?>>(
        '$_secureTokenBase/token',
        queryParameters: {'key': _apiKey},
        data: {'grant_type': 'refresh_token', 'refresh_token': refreshToken},
      );
      final data = res.data;
      if (data == null) return const Err(UnknownFailure('empty refresh body'));
      final idToken = data['id_token'] as String?;
      final nextRefresh = data['refresh_token'] as String?;
      final expiresSec = int.tryParse('${data['expires_in'] ?? ''}');
      if (idToken == null || nextRefresh == null || expiresSec == null) {
        return const Err(UnknownFailure('malformed refresh response'));
      }
      return Ok(
        StoredTokens(
          accessToken: idToken,
          refreshToken: nextRefresh,
          expiresAtUtc: _clock.nowUtc().add(Duration(seconds: expiresSec)),
          email: email,
        ),
      );
    } on DioException catch (e) {
      return Err(_mapError(e, isRefresh: true));
    } catch (e) {
      return Err(UnknownFailure(e.toString()));
    }
  }

  Future<Result<StoredTokens>> _authenticate({
    required String endpoint,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post<Map<String, Object?>>(
        endpoint,
        queryParameters: {'key': _apiKey},
        data: {
          'email': email,
          'password': password,
          'returnSecureToken': true,
        },
      );
      final data = res.data;
      if (data == null) return const Err(UnknownFailure('empty auth body'));
      final idToken = data['idToken'] as String?;
      final refreshToken = data['refreshToken'] as String?;
      final expiresSec = int.tryParse('${data['expiresIn'] ?? ''}');
      final resolvedEmail = (data['email'] as String?) ?? email;
      if (idToken == null || refreshToken == null || expiresSec == null) {
        return const Err(UnknownFailure('malformed auth response'));
      }
      return Ok(
        StoredTokens(
          accessToken: idToken,
          refreshToken: refreshToken,
          expiresAtUtc: _clock.nowUtc().add(Duration(seconds: expiresSec)),
          email: resolvedEmail,
        ),
      );
    } on DioException catch (e) {
      return Err(_mapError(e));
    } catch (e) {
      return Err(UnknownFailure(e.toString()));
    }
  }

  Failure _mapError(DioException e, {bool isRefresh = false}) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const TimeoutFailure('auth timeout');
    }
    final status = e.response?.statusCode;
    if (status == null) return const NetworkFailure('auth network failure');
    final body = e.response?.data;
    final code = body is Map<String, Object?>
        ? ((body['error'] is Map<String, Object?>)
              ? (body['error']! as Map<String, Object?>)['message'] as String?
              : null)
        : null;
    if (isRefresh) {
      return UnauthorisedFailure(code ?? 'refresh_failed');
    }
    return switch (code) {
      'EMAIL_EXISTS' => const ValidationFailure(
        'An account with that email already exists.',
      ),
      'INVALID_EMAIL' => const ValidationFailure('Enter a valid email.'),
      'WEAK_PASSWORD' ||
      'WEAK_PASSWORD : Password should be at least 6 characters' =>
        const ValidationFailure('Password must be at least 8 characters.'),
      'EMAIL_NOT_FOUND' ||
      'INVALID_PASSWORD' ||
      'INVALID_LOGIN_CREDENTIALS' ||
      'USER_DISABLED' => UnauthorisedFailure(code ?? 'invalid_credentials'),
      'TOO_MANY_ATTEMPTS_TRY_LATER' => const NetworkFailure('rate_limited'),
      _ when status >= 500 => NetworkFailure('auth_$status'),
      _ => UnknownFailure(code ?? 'auth_http_$status'),
    };
  }
}
