import 'dart:async';

import '../../core/clock.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../local/local_cache_store.dart';
import '../local/secure_token_store.dart';
import '../remote/firebase_auth_client.dart';

/// Production [AuthRepository] backed by Firebase Auth + secure token storage.
final class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._firebase,
    required this._tokenStore,
    required LocalCacheStore cacheStore,
    this._clock = const SystemClock(),
  }) : _cache = cacheStore;

  final FirebaseAuthClient _firebase;
  final TokenStore _tokenStore;
  final LocalCacheStore _cache;
  final Clock _clock;
  final _signedInChanges = StreamController<bool>.broadcast();

  @override
  Future<Result<void>> signIn({
    required String email,
    required String password,
  }) async {
    final r = await _firebase.signIn(email: email, password: password);
    return switch (r) {
      Ok(:final value) => _persistLogin(value),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<void>> signUp({
    required String email,
    required String password,
  }) async {
    final r = await _firebase.signUp(email: email, password: password);
    return switch (r) {
      Ok(:final value) => _persistLogin(value),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<void>> sendPasswordReset({required String email}) =>
      _firebase.sendPasswordReset(email: email);

  Future<Result<void>> _persistLogin(StoredTokens tokens) async {
    try {
      await _tokenStore.write(tokens);
      if (!_signedInChanges.isClosed) _signedInChanges.add(true);
      return const Ok(null);
    } catch (e) {
      return Err(StorageFailure(e.toString()));
    }
  }

  @override
  Future<Result<bool>> restoreSession() async {
    try {
      final stored = await _tokenStore.read();
      if (stored == null) return const Ok(false);
      final now = _clock.nowUtc();
      if (stored.expiresAtUtc.isAfter(now.add(const Duration(minutes: 1)))) {
        return const Ok(true);
      }
      final fresh = await refreshAccessToken();
      return Ok(fresh != null);
    } catch (e) {
      return Err(StorageFailure(e.toString()));
    }
  }

  /// Refreshes the Firebase ID token silently using the stored refresh token.
  /// Returns the new access token or null if the refresh failed.
  Future<String?> refreshAccessToken() async {
    final stored = await _tokenStore.read();
    if (stored == null) return null;
    final refreshed = await _firebase.refresh(
      stored.refreshToken,
      email: stored.email,
    );
    return switch (refreshed) {
      Ok(:final value) => () async {
        await _tokenStore.write(value);
        return value.accessToken;
      }(),
      Err() => null,
    };
  }

  /// Clears stored tokens and cache when refresh fails after a 401.
  Future<void> forceSessionExpired() async {
    await _tokenStore.clear();
    await _cache.clear();
    if (!_signedInChanges.isClosed) _signedInChanges.add(false);
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _tokenStore.clear();
      await _cache.clear();
      if (!_signedInChanges.isClosed) _signedInChanges.add(false);
      return const Ok(null);
    } catch (e) {
      return Err(StorageFailure(e.toString()));
    }
  }

  @override
  Stream<bool> watchSignedIn() => _signedInChanges.stream;

  @override
  Future<Result<String>> currentAccountEmail() async {
    try {
      final stored = await _tokenStore.read();
      final email = stored?.email;
      if (email == null || email.isEmpty) {
        return const Err(UnauthorisedFailure('no stored email'));
      }
      return Ok(email);
    } catch (e) {
      return Err(StorageFailure(e.toString()));
    }
  }
}
