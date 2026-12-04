import '../../core/result.dart';
import '../repositories/auth_repository.dart';

/// Signs out; the data layer also clears tokens and the cache.
final class SignOut {
  /// Creates the use case.
  const SignOut(this._auth);
  final AuthRepository _auth;

  /// Signs out.
  Future<Result<void>> call() => _auth.signOut();
}
