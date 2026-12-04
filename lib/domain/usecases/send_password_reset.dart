import '../../core/result.dart';
import '../repositories/auth_repository.dart';

/// Requests a password reset email for an owner account.
final class SendPasswordReset {
  /// Creates the use case.
  const SendPasswordReset(this._auth);
  final AuthRepository _auth;

  /// Sends a password reset link to the trimmed [email].
  Future<Result<void>> call({required String email}) =>
      _auth.sendPasswordReset(email: email.trim());
}
