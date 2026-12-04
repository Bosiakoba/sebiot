import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/constants.dart';
import '../../../core/failure.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../shared/presentation/widgets/demo_tag.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/socket_visual.dart';
import '../../shared/presentation/widgets/status_banner.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/pairing_controller.dart';

class PairPage extends ConsumerStatefulWidget {
  const PairPage({super.key});

  @override
  ConsumerState<PairPage> createState() => _PairPageState();
}

class _PairPageState extends ConsumerState<PairPage> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ctl = ref.read(pairingControllerProvider.notifier);
    if (!await ctl.submit(_code.text)) return;
    if (await ctl.notificationsDecided() == null && mounted) {
      final allow = await showTactileSheet<bool>(
        context: context,
        isDismissible: false,
        enableDrag: false,
        builder: (c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TactileSheetHeader(
              icon: Icons.notifications_active_outlined,
              title: AuthStrings.notifyTitle,
              subtitle: AuthStrings.notifyBody,
            ),
            const SizedBox(height: Space.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(c).pop(false),
                    child: const Text(AuthStrings.notifyNotNow),
                  ),
                ),
                const SizedBox(width: Space.smd),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(c).pop(true),
                    child: const Text(AuthStrings.notifyAllow),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
      await ctl.answerNotifications(allow: allow ?? false);
    }
    await ctl.finish();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pairingControllerProvider);
    final failure = state.failure;
    final message = switch (failure) {
      null => null,
      NotFoundFailure() => AuthStrings.codeUnknown,
      ValidationFailure() => AuthStrings.codeShape,
      _ => FailureMessages.of(failure),
    };
    final glow = context.tactile.glowActive;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.85),
            radius: 0.95,
            colors: [
              glow.withValues(alpha: Emphasis.glowSoft),
              glow.withValues(alpha: 0),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Sizes.formMaxWidth),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FadeSlideIn(
                        order: 0,
                        child: Center(
                          child: TactileSocketShowcase(
                            state: SwitchState.on,
                            size: Sizes.socketStage + Space.xl,
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.lg),
                      FadeSlideIn(
                        order: 1,
                        child: Text(
                          AuthStrings.pairTitle,
                          style: context.text.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                      FadeSlideIn(
                        order: 2,
                        child: Text(
                          AuthStrings.pairBody,
                          textAlign: TextAlign.center,
                          style: context.text.bodyLarge?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.lg),
                      if (message != null) ...[
                        StatusBanner(kind: BannerKind.fault, message: message),
                        const SizedBox(height: Space.md),
                      ],
                      FadeSlideIn(
                        order: 3,
                        child: InstrumentCard(
                          padding: const EdgeInsets.all(Space.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _code,
                                textCapitalization:
                                    TextCapitalization.characters,
                                autocorrect: false,
                                enableSuggestions: false,
                                maxLength: kPairingCodeMaxLength + 4,
                                inputFormatters: [_UpperCase()],
                                style: context.readings.readingSmall,
                                decoration: const InputDecoration(
                                  labelText: AuthStrings.pairingCode,
                                  counterText: '',
                                  prefixIcon: Icon(Icons.pin_outlined),
                                ),
                                onFieldSubmitted: (_) => _submit(),
                                validator: (v) =>
                                    PairingController.isValidShape(v ?? '')
                                    ? null
                                    : AuthStrings.codeShape,
                              ),
                              const SizedBox(height: Space.lg),
                              FilledButton(
                                onPressed: state.submitting ? null : _submit,
                                child: const Text(AuthStrings.pairButton),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.md),
                      FadeSlideIn(
                        order: 4,
                        child: InstrumentCard(
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            leading: Icon(
                              Icons.wifi_rounded,
                              color: context.colors.primary,
                            ),
                            title: const Text(AuthStrings.wifiHelpLink),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(Routes.wifi),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.md),
                      const Center(
                        child: DemoTag(label: AuthStrings.pairDemoHint),
                      ),
                    ],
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

class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
