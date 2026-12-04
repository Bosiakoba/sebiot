import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../../domain/entities/board.dart';
import '../providers.dart';

/// Where the app is in sign-in and pairing.
enum SessionStatus { unknown, signedOut, signedInNoBoard, ready }

/// Session state, read by the router redirect.
final class SessionState {
  const SessionState(
    this.status, {
    this.sessionEnded = false,
    this.justPaired = false,
  });
  final SessionStatus status;

  /// True when the session ended by itself (shown on Sign in).
  final bool sessionEnded;

  /// True right after pairing succeeds so the animated setup screen plays once.
  final bool justPaired;
}

/// Restores the session on launch and follows sign-in, pairing and
/// sign-out (master prompt 10.7).
class SessionController extends Notifier<SessionState> {
  StreamSubscription<bool>? _sub;
  bool _signingOut = false;

  @override
  SessionState build() {
    _sub = ref.watch(authRepositoryProvider).watchSignedIn().listen((signedIn) {
      if (!signedIn && state.status != SessionStatus.signedOut) {
        state = SessionState(
          SessionStatus.signedOut,
          sessionEnded: !_signingOut,
        );
      }
    });
    ref.onDispose(() => _sub?.cancel());
    Future.microtask(_restore);
    return const SessionState(SessionStatus.unknown);
  }

  Future<void> _restore() async {
    final restored = await ref.read(restoreSessionProvider).call();
    if (!ref.mounted) return;
    if (restored.valueOrNull != true) {
      state = const SessionState(SessionStatus.signedOut);
      return;
    }
    await _resolveBoard();
  }

  Future<void> _resolveBoard() async {
    final board = await ref.read(boardRepositoryProvider).getBoard();
    if (!ref.mounted) return;
    state = switch (board) {
      Ok(value: null) => const SessionState(SessionStatus.signedInNoBoard),
      Ok() => const SessionState(SessionStatus.ready),
      Err(failure: UnauthorisedFailure()) => const SessionState(
        SessionStatus.signedOut,
        sessionEnded: true,
      ),
      Err(failure: NotFoundFailure()) => const SessionState(
        SessionStatus.signedInNoBoard,
      ),
      // Network trouble: the Dashboard shows its own offline state.
      Err() => const SessionState(SessionStatus.ready),
    };
  }

  /// Signs in, then decides between pairing and the Dashboard.
  Future<Result<void>> signIn(String email, String password) async {
    final r = await ref
        .read(signInProvider)
        .call(email: email, password: password);
    if (r is Ok<void>) {
      _signingOut = false;
      await _resolveBoard();
    }
    return r;
  }

  /// Creates an account and signs in, then routes to pairing or Dashboard.
  Future<Result<void>> signUp(String email, String password) async {
    final r = await ref
        .read(signUpProvider)
        .call(email: email, password: password);
    if (r is Ok<void>) {
      _signingOut = false;
      await _resolveBoard();
    }
    return r;
  }

  /// Called after pairing succeeds.
  void paired(Board board) =>
      state = const SessionState(SessionStatus.ready, justPaired: true);

  /// Called once the post-pairing animated setup sequence completes.
  void completeSetup() {
    if (state.status == SessionStatus.ready && state.justPaired) {
      state = const SessionState(SessionStatus.ready);
    }
  }

  /// Called after the board is unpaired.
  void unpaired() => state = const SessionState(SessionStatus.signedInNoBoard);

  /// Signs out on the owner's request.
  Future<void> signOut() async {
    _signingOut = true;
    await ref.read(signOutProvider).call();
    if (!ref.mounted) return;
    state = const SessionState(SessionStatus.signedOut);
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);
