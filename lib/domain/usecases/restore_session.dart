import '../../core/result.dart';
import '../repositories/auth_repository.dart';

/// Checks for a valid stored session on launch.
final class RestoreSession {
  /// Creates the use case.
  const RestoreSession(this._auth);
  final AuthRepository _auth;

  /// True if signed in.
  Future<Result<bool>> call() => _auth.restoreSession();
}
