import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../shared/application/session_controller.dart';

/// Field problems on the sign-in form.
enum SignInIssue { emailEmpty, emailInvalid, passwordEmpty }

/// Sign-in screen state.
final class SignInState {
  const SignInState({this.submitting = false, this.failure});
  final bool submitting;
  final Failure? failure;
}

class SignInController extends Notifier<SignInState> {
  @override
  SignInState build() => const SignInState();

  static SignInIssue? checkEmail(String email) {
    final e = email.trim();
    if (e.isEmpty) return SignInIssue.emailEmpty;
    if (!e.contains('@')) return SignInIssue.emailInvalid;
    return null;
  }

  static SignInIssue? checkPassword(String password) =>
      password.isEmpty ? SignInIssue.passwordEmpty : null;

  Future<void> submit(String email, String password) async {
    if (state.submitting) return;
    state = const SignInState(submitting: true);
    final r = await ref.read(sessionProvider.notifier).signIn(email, password);
    if (!ref.mounted) return;
    state = SignInState(failure: r.failureOrNull);
  }
}

final signInControllerProvider =
    NotifierProvider.autoDispose<SignInController, SignInState>(
      SignInController.new,
    );
