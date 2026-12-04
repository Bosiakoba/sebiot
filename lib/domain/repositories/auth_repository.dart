import '../../core/result.dart';

/// Sign-in and session.
abstract interface class AuthRepository {
  /// Signs in.
  Future<Result<void>> signIn({
    required String email,
    required String password,
  });

  /// Creates a new owner account and signs in.
  Future<Result<void>> signUp({
    required String email,
    required String password,
  });

  /// Sends a password-reset email.
  Future<Result<void>> sendPasswordReset({required String email});

  /// Signs out and clears tokens and the cache.
  Future<Result<void>> signOut();

  /// True if a valid session exists.
  Future<Result<bool>> restoreSession();

  /// Emits false when the session ends.
  Stream<bool> watchSignedIn();

  /// The signed-in account's email.
  Future<Result<String>> currentAccountEmail();
}
