import '../../core/result.dart';
import '../repositories/auth_repository.dart';

/// Signs the owner in.
final class SignIn {
  /// Creates the use case.
  const SignIn(this._auth);
  final AuthRepository _auth;

  /// Signs in with trimmed email.
  Future<Result<void>> call({
    required String email,
    required String password,
  }) => _auth.signIn(email: email.trim(), password: password);
}
