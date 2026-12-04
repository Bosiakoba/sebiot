import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persisted authentication token bundle stored exclusively in platform
/// secure storage (Keystore on Android, Keychain on iOS).
final class StoredTokens {
  const StoredTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAtUtc,
    this.email,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAtUtc;
  final String? email;
}

/// Interface for secure token persistence so tests can swap an in-memory store.
abstract interface class TokenStore {
  Future<StoredTokens?> read();
  Future<void> write(StoredTokens tokens);
  Future<void> clear();
}

/// Platform secure storage implementation (master prompt 11.5).
final class FlutterSecureTokenStore implements TokenStore {
  FlutterSecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _kAccessToken = 'access_token';
  static const _kRefreshToken = 'refresh_token';
  static const _kExpiresAt = 'access_expires_at';
  static const _kEmail = 'account_email';

  @override
  Future<StoredTokens?> read() async {
    final access = await _storage.read(key: _kAccessToken);
    final refresh = await _storage.read(key: _kRefreshToken);
    final expiresRaw = await _storage.read(key: _kExpiresAt);
    final email = await _storage.read(key: _kEmail);
    if (access == null || refresh == null || expiresRaw == null) return null;
    final expiresAt = DateTime.tryParse(expiresRaw)?.toUtc();
    if (expiresAt == null) return null;
    return StoredTokens(
      accessToken: access,
      refreshToken: refresh,
      expiresAtUtc: expiresAt,
      email: email,
    );
  }

  @override
  Future<void> write(StoredTokens tokens) async {
    await _storage.write(key: _kAccessToken, value: tokens.accessToken);
    await _storage.write(key: _kRefreshToken, value: tokens.refreshToken);
    await _storage.write(
      key: _kExpiresAt,
      value: tokens.expiresAtUtc.toUtc().toIso8601String(),
    );
    if (tokens.email != null) {
      await _storage.write(key: _kEmail, value: tokens.email);
    }
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
    await _storage.delete(key: _kExpiresAt);
    await _storage.delete(key: _kEmail);
  }
}

/// In-memory [TokenStore] for unit tests.
final class MemoryTokenStore implements TokenStore {
  StoredTokens? _tokens;

  @override
  Future<StoredTokens?> read() async => _tokens;

  @override
  Future<void> write(StoredTokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;
}
