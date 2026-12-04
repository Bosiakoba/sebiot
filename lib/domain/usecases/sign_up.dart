import '../../core/result.dart';
import '../repositories/auth_repository.dart';

/// Creates a new owner account and signs in.
final class SignUp {
  /// Creates the use case.
  const SignUp(this._auth);
  final AuthRepository _auth;

  /// Creates an account with trimmed email.
  Future<Result<void>> call({
    required String email,
    required String password,
  }) => _auth.signUp(email: email.trim(), password: password);
}
