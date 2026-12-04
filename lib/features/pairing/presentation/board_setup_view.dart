import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/theme_access.dart';

/// Animated setup screen shown once right after pairing a board before
/// revealing the live Dashboard.
class BoardSetupView extends StatefulWidget {
  const BoardSetupView({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<BoardSetupView> createState() => _BoardSetupViewState();
}

class _BoardSetupViewState extends State<BoardSetupView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: Motion.setupSequence,
  );
  bool _completed = false;

  static const _steps = [
    AuthStrings.setupStepLink,
    AuthStrings.setupStepSockets,
    AuthStrings.setupStepMains,
  ];

  @override
  void initState() {
    super.initState();
    _ctl.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_completed) {
        _completed = true;
        widget.onComplete();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_completed) return;
    if (context.reduceMotion) {
      _completed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onComplete();
      });
      return;
    }
    if (!_ctl.isAnimating) {
      _ctl.forward();
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final glow = context.tactile.glowActive;
    final status = context.status;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.55),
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
              padding: const EdgeInsets.all(Space.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Sizes.formMaxWidth),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FadeSlideIn(
                      order: 0,
                      child: Center(
                        child: SocketPulseLoader(
                          size: Sizes.socketStage + Space.xl,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    FadeSlideIn(
                      order: 1,
                      child: Text(
                        AuthStrings.setupTitle,
                        textAlign: TextAlign.center,
                        style: context.text.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    FadeSlideIn(
                      order: 2,
                      child: Text(
                        AuthStrings.setupSubtitle,
                        textAlign: TextAlign.center,
                        style: context.text.bodyMedium?.copyWith(
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    FadeSlideIn(
                      order: 3,
                      child: AnimatedBuilder(
                        animation: _ctl,
                        builder: (context, _) {
                          final progress = _ctl.value;
                          final allDone = progress >= 0.94;
                          return InstrumentCard(
                            highlighted: true,
                            glowColor: allDone ? status.confirmed : glow,
                            padding: const EdgeInsets.all(Space.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < _steps.length; i++) ...[
                                  if (i > 0) const SizedBox(height: Space.smd),
                                  _SetupStepRow(
                                    label: _steps[i],
                                    done: progress >= (i + 1) * 0.28,
                                    active:
                                        progress >= i * 0.28 &&
                                        progress < (i + 1) * 0.28,
                                  ),
                                ],
                                const SizedBox(height: Space.md),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    Radii.chip,
                                  ),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: Sizes.sheetHandleHeight,
                                    color: allDone
                                        ? status.confirmed
                                        : c.primary,
                                    backgroundColor: c.surfaceContainerHigh,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStepRow extends StatelessWidget {
  const _SetupStepRow({
    required this.label,
    required this.done,
    required this.active,
  });

  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final status = context.status;
    final accent = done
        ? status.confirmed
        : active
        ? c.primary
        : c.outlineVariant;

    return Row(
      children: [
        AnimatedContainer(
          duration: context.reduceMotion ? Duration.zero : Motion.quick,
          width: Sizes.iconLg,
          height: Sizes.iconLg,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done || active
                ? accent.withValues(alpha: Emphasis.subtle)
                : c.surfaceContainer,
            border: Border.all(
              color: accent,
              width: done || active ? Sizes.spinnerStroke : Sizes.hairline,
            ),
          ),
          child: Icon(
            done
                ? Icons.check_rounded
                : active
                ? Icons.bolt_rounded
                : Icons.circle,
            size: done || active ? Sizes.iconXs : Space.xs + Space.xxs,
            color: accent,
          ),
        ),
        const SizedBox(width: Space.smd),
        Expanded(
          child: Text(
            label,
            style: context.text.bodyMedium?.copyWith(
              color: done || active ? c.onSurface : c.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
