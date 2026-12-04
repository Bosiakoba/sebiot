import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../shared/application/session_controller.dart';
import '../../shared/providers.dart';

/// Field problems on the auth form.
enum SignInIssue {
  emailEmpty,
  emailInvalid,
  passwordEmpty,
  passwordTooShort,
  passwordMismatch,
}

/// Whether the user is signing in or creating a new account.
enum AuthMode { signIn, signUp }

/// Auth screen state.
final class SignInState {
  const SignInState({
    this.mode = AuthMode.signIn,
    this.submitting = false,
    this.failure,
  });

  final AuthMode mode;
  final bool submitting;
  final Failure? failure;
}

class SignInController extends Notifier<SignInState> {
  static const _minSignUpPasswordLength = 8;

  @override
  SignInState build() => const SignInState();

  static SignInIssue? checkEmail(String email) {
    final e = email.trim();
    if (e.isEmpty) return SignInIssue.emailEmpty;
    if (!e.contains('@')) return SignInIssue.emailInvalid;
    return null;
  }

  static SignInIssue? checkPassword(
    String password, {
    bool isSignUp = false,
  }) {
    if (password.isEmpty) return SignInIssue.passwordEmpty;
    if (isSignUp && password.length < _minSignUpPasswordLength) {
      return SignInIssue.passwordTooShort;
    }
    return null;
  }

  static SignInIssue? checkConfirmPassword(String password, String confirm) {
    if (confirm.isEmpty) return SignInIssue.passwordEmpty;
    if (confirm != password) return SignInIssue.passwordMismatch;
    return null;
  }

  void setMode(AuthMode mode) {
    if (state.submitting || state.mode == mode) return;
    state = SignInState(mode: mode);
  }

  Future<void> submit(String email, String password) async {
    if (state.submitting) return;
    final mode = state.mode;
    state = SignInState(mode: mode, submitting: true);
    final session = ref.read(sessionProvider.notifier);
    final r = mode == AuthMode.signUp
        ? await session.signUp(email, password)
        : await session.signIn(email, password);
    if (!ref.mounted) return;
    state = SignInState(mode: mode, failure: r.failureOrNull);
  }

  Future<Result<void>> sendPasswordReset(String email) =>
      ref.read(sendPasswordResetProvider).call(email: email);
}

final signInControllerProvider =
    NotifierProvider.autoDispose<SignInController, SignInState>(
      SignInController.new,
    );
