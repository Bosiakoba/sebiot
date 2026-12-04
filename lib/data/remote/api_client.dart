import 'package:dio/dio.dart';

import '../../core/constants.dart';
import '../../core/failure.dart';
import '../../core/result.dart';

/// HTTP client wrapper enforcing Master Prompt 11.1 & 11.4 rules:
/// - TLS base URL and connect/receive timeouts
/// - GET retries up to 2 times on transient network failures (500 ms, 1 s)
/// - POST/DELETE never retry
/// - Exact HTTP status + `error.code` mapping to sealed [Failure]s
final class ApiClient {
  ApiClient(
    this.dio, {
    this.retryDelays = kGetRetryDelays,
  });

  final Dio dio;
  final List<Duration> retryDelays;

  Future<Result<T>> get<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    required T Function(Object? data, int statusCode) parse,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        final res = await dio.get<Object?>(
          path,
          queryParameters: queryParameters,
        );
        return _safeParse(res.data, res.statusCode ?? 200, parse);
      } on DioException catch (e) {
        final canRetry = _isTransientNetwork(e) && attempt < retryDelays.length;
        if (!canRetry) return Err(mapDioError(e));
        await Future<void>.delayed(retryDelays[attempt]);
        attempt++;
      } catch (e) {
        return Err(UnknownFailure(e.toString()));
      }
    }
  }

  Future<Result<T>> post<T>(
    String path, {
    Object? data,
    required T Function(Object? data, int statusCode) parse,
  }) async {
    try {
      final res = await dio.post<Object?>(path, data: data);
      return _safeParse(res.data, res.statusCode ?? 200, parse);
    } on DioException catch (e) {
      return Err(mapDioError(e));
    } catch (e) {
      return Err(UnknownFailure(e.toString()));
    }
  }

  Future<Result<void>> delete(String path) async {
    try {
      await dio.delete<Object?>(path);
      return const Ok(null);
    } on DioException catch (e) {
      return Err(mapDioError(e));
    } catch (e) {
      return Err(UnknownFailure(e.toString()));
    }
  }

  Result<T> _safeParse<T>(
    Object? data,
    int statusCode,
    T Function(Object? data, int statusCode) parse,
  ) {
    try {
      return Ok(parse(data, statusCode));
    } catch (e) {
      return Err(UnknownFailure('malformed response: $e'));
    }
  }

  bool _isTransientNetwork(DioException e) =>
      e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.unknown;

  static Failure mapDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const TimeoutFailure('http timeout');
    }
    final status = e.response?.statusCode;
    if (status == null) return const NetworkFailure('no response');

    final data = e.response?.data;
    String? code;
    String? message;
    if (data is Map<String, Object?>) {
      final err = data['error'];
      if (err is Map<String, Object?>) {
        code = err['code'] as String?;
        message = err['message'] as String?;
      }
    }

    return switch (status) {
      400 || 422 => ValidationFailure(message ?? code ?? 'validation_failed'),
      401 => UnauthorisedFailure(message ?? code ?? 'unauthorised'),
      404 => NotFoundFailure(message ?? code ?? 'not_found'),
      409 when code == 'board_offline' => BoardOfflineFailure(
        message ?? 'board_offline',
      ),
      409 => RejectedFailure(message ?? 'conflict', code ?? 'refused'),
      429 => NetworkFailure(message ?? 'rate_limited'),
      >= 500 => NetworkFailure(message ?? 'server_$status'),
      _ => UnknownFailure(message ?? code ?? 'http_$status'),
    };
  }
}
