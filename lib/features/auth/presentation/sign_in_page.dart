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
  bool _obscured = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _issueText(SignInIssue? i) => switch (i) {
    SignInIssue.emailEmpty => AuthStrings.emailEmpty,
    SignInIssue.emailInvalid => AuthStrings.emailInvalid,
    SignInIssue.passwordEmpty => AuthStrings.passwordEmpty,
    null => null,
  };

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    TextInput.finishAutofillContext();
    ref
        .read(signInControllerProvider.notifier)
        .submit(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signInControllerProvider);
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
                                Row(
                                  children: [
                                    Container(
                                      width: Sizes.numberBadge,
                                      height: Sizes.numberBadge,
                                      decoration: BoxDecoration(
                                        color: c.primaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          Radii.badge,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.person_outline_rounded,
                                        size: Sizes.iconSm,
                                        color: c.onPrimaryContainer,
                                      ),
                                    ),
                                    const SizedBox(width: Space.sm),
                                    Expanded(
                                      child: Text(
                                        AuthStrings.ownerAccount,
                                        style: context.text.titleSmall,
                                      ),
                                    ),
                                  ],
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
                                  autofillHints: const [AutofillHints.password],
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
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
                                    SignInController.checkPassword(v ?? ''),
                                  ),
                                ),
                                const SizedBox(height: Space.lg),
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
                                      : const Text(AuthStrings.signIn),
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
