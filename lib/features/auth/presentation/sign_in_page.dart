import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/failure.dart';
import '../../shared/application/session_controller.dart';
import '../../shared/presentation/widgets/brand_mark.dart';
import '../../shared/presentation/widgets/demo_tag.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/status_banner.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/sign_in_controller.dart';

class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscured = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _issueText(SignInIssue? i) => switch (i) {
    SignInIssue.emailEmpty => AuthStrings.emailEmpty,
    SignInIssue.emailInvalid => AuthStrings.emailInvalid,
    SignInIssue.passwordEmpty => AuthStrings.passwordEmpty,
    SignInIssue.passwordTooShort => AuthStrings.passwordTooShort,
    SignInIssue.passwordMismatch => AuthStrings.passwordMismatch,
    null => null,
  };

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    TextInput.finishAutofillContext();
    ref
        .read(signInControllerProvider.notifier)
        .submit(_email.text, _password.text);
  }

  Future<void> _openResetSheet() async {
    final sent = await showTactileSheet<bool>(
      context: context,
      builder: (_) => _ResetPasswordSheet(initialEmail: _email.text.trim()),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AuthStrings.resetLinkSent)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signInControllerProvider);
    final isSignUp = state.mode == AuthMode.signUp;
    final sessionEnded = ref.watch(
      sessionProvider.select((s) => s.sessionEnded),
    );
    final failure = state.failure;
    final banner = switch (failure) {
      UnauthorisedFailure() => AuthStrings.wrongCredentials,
      null => sessionEnded ? AuthStrings.sessionEnded : null,
      _ => FailureMessages.of(failure),
    };
    final glow = context.tactile.glowActive;
    final c = context.colors;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.82),
            radius: 0.95,
            colors: [
              glow.withValues(alpha: Emphasis.glowStrong),
              glow.withValues(alpha: Emphasis.faint),
              c.surface.withValues(alpha: 0),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Space.md,
                Space.lg,
                Space.md,
                Space.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Sizes.formMaxWidth),
                child: AutofillGroup(
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const FadeSlideIn(
                          order: 0,
                          child: Center(
                            child: BrandMark(
                              size: Sizes.socketStage + Space.md,
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.lg),
                        FadeSlideIn(
                          order: 1,
                          child: Text(
                            CommonStrings.appName,
                            textAlign: TextAlign.center,
                            style: context.text.headlineMedium,
                          ),
                        ),
                        const SizedBox(height: Space.xs),
                        FadeSlideIn(
                          order: 2,
                          child: Text(
                            AuthStrings.signInSubtitle,
                            textAlign: TextAlign.center,
                            style: context.text.bodyMedium?.copyWith(
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.lg),
                        if (banner != null) ...[
                          StatusBanner(
                            kind:
                                failure is UnauthorisedFailure ||
                                    failure == null
                                ? BannerKind.warning
                                : BannerKind.fault,
                            icon: Icons.lock_outline_rounded,
                            message: banner,
                          ),
                          const SizedBox(height: Space.md),
                        ],
                        FadeSlideIn(
                          order: 3,
                          child: InstrumentCard(
                            highlighted: true,
                            glowColor: glow,
                            padding: const EdgeInsets.all(Space.lg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SegmentedButton<AuthMode>(
                                  showSelectedIcon: false,
                                  segments: const [
                                    ButtonSegment(
                                      value: AuthMode.signIn,
                                      label: Text(AuthStrings.signIn),
                                    ),
                                    ButtonSegment(
                                      value: AuthMode.signUp,
                                      label: Text(AuthStrings.createAccount),
                                    ),
                                  ],
                                  selected: {state.mode},
                                  onSelectionChanged: state.submitting
                                      ? null
                                      : (s) {
                                          _form.currentState?.reset();
                                          ref
                                              .read(
                                                signInControllerProvider
                                                    .notifier,
                                              )
                                              .setMode(s.first);
                                        },
                                ),
                                const SizedBox(height: Space.md),
                                TextFormField(
                                  controller: _email,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  decoration: const InputDecoration(
                                    labelText: AuthStrings.email,
                                    prefixIcon: Icon(
                                      Icons.alternate_email_rounded,
                                    ),
                                  ),
                                  validator: (v) => _issueText(
                                    SignInController.checkEmail(v ?? ''),
                                  ),
                                ),
                                const SizedBox(height: Space.md),
                                TextFormField(
                                  controller: _password,
                                  obscureText: _obscured,
                                  autofillHints: [
                                    if (isSignUp)
                                      AutofillHints.newPassword
                                    else
                                      AutofillHints.password,
                                  ],
                                  textInputAction: isSignUp
                                      ? TextInputAction.next
                                      : TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!isSignUp) _submit();
                                  },
                                  decoration: InputDecoration(
                                    labelText: AuthStrings.password,
                                    prefixIcon: const Icon(Icons.key_outlined),
                                    suffixIcon: IconButton(
                                      tooltip: _obscured
                                          ? AuthStrings.showPassword
                                          : AuthStrings.hidePassword,
                                      icon: Icon(
                                        _obscured
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                      onPressed: () => setState(
                                        () => _obscured = !_obscured,
                                      ),
                                    ),
                                  ),
                                  validator: (v) => _issueText(
                                    SignInController.checkPassword(
                                      v ?? '',
                                      isSignUp: isSignUp,
                                    ),
                                  ),
                                ),
                                if (isSignUp) ...[
                                  const SizedBox(height: Space.md),
                                  TextFormField(
                                    controller: _confirm,
                                    obscureText: _obscured,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: const InputDecoration(
                                      labelText: AuthStrings.confirmPassword,
                                      prefixIcon: Icon(
                                        Icons.lock_outline_rounded,
                                      ),
                                    ),
                                    validator: (v) => _issueText(
                                      SignInController.checkConfirmPassword(
                                        _password.text,
                                        v ?? '',
                                      ),
                                    ),
                                  ),
                                ] else
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: state.submitting
                                          ? null
                                          : _openResetSheet,
                                      child: const Text(
                                        AuthStrings.forgotPassword,
                                      ),
                                    ),
                                  ),
                                SizedBox(
                                  height: isSignUp ? Space.lg : Space.sm,
                                ),
                                FilledButton(
                                  onPressed: state.submitting ? null : _submit,
                                  child: state.submitting
                                      ? SizedBox.square(
                                          dimension: Sizes.iconMd,
                                          child: CircularProgressIndicator(
                                            strokeWidth: Sizes.progressStroke,
                                            color: c.onPrimary,
                                            semanticsLabel:
                                                CommonStrings.loading,
                                          ),
                                        )
                                      : Text(
                                          isSignUp
                                              ? AuthStrings.createAccount
                                              : AuthStrings.signIn,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.md),
                        FadeSlideIn(
                          order: 4,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: Sizes.iconXs,
                                color: c.onSurfaceVariant,
                              ),
                              const SizedBox(width: Space.xs),
                              Flexible(
                                child: Text(
                                  AuthStrings.securityNote,
                                  textAlign: TextAlign.center,
                                  style: context.text.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Space.md),
                        const Center(
                          child: DemoTag(label: AuthStrings.demoHint),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResetPasswordSheet extends ConsumerStatefulWidget {
  const _ResetPasswordSheet({required this.initialEmail});
  final String initialEmail;

  @override
  ConsumerState<_ResetPasswordSheet> createState() =>
      _ResetPasswordSheetState();
}

class _ResetPasswordSheetState extends ConsumerState<_ResetPasswordSheet> {
  late final _email = TextEditingController(text: widget.initialEmail);
  final _form = GlobalKey<FormState>();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final r = await ref
        .read(signInControllerProvider.notifier)
        .sendPasswordReset(_email.text);
    if (!mounted) return;
    r.when(
      ok: (_) => Navigator.of(context).pop(true),
      err: (f) => setState(() {
        _sending = false;
        _error = FailureMessages.of(f);
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TactileSheetHeader(
          icon: Icons.lock_reset_rounded,
          title: AuthStrings.resetPasswordTitle,
          subtitle: AuthStrings.resetPasswordSubtitle,
        ),
        const SizedBox(height: Space.lg),
        TextFormField(
          controller: _email,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _send(),
          decoration: const InputDecoration(
            labelText: AuthStrings.email,
            prefixIcon: Icon(Icons.alternate_email_rounded),
          ),
          validator: (v) {
            final issue = SignInController.checkEmail(v ?? '');
            return switch (issue) {
              SignInIssue.emailEmpty => AuthStrings.emailEmpty,
              SignInIssue.emailInvalid => AuthStrings.emailInvalid,
              _ => null,
            };
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: Space.sm),
          Text(
            _error!,
            style: context.text.bodySmall?.copyWith(
              color: context.status.fault,
            ),
          ),
        ],
        const SizedBox(height: Space.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _sending ? null : () => Navigator.of(context).pop(),
                child: const Text(CommonStrings.cancel),
              ),
            ),
            const SizedBox(width: Space.smd),
            Expanded(
              child: FilledButton(
                onPressed: _sending ? null : _send,
                child: _sending
                    ? SizedBox.square(
                        dimension: Sizes.iconMd,
                        child: CircularProgressIndicator(
                          strokeWidth: Sizes.progressStroke,
                          color: context.colors.onPrimary,
                        ),
                      )
                    : const Text(AuthStrings.sendResetLink),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
