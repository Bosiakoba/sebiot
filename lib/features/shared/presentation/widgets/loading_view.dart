import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../domain/entities/socket_unit.dart';
import 'socket_visual.dart';
import 'theme_access.dart';

/// Animated tactile socket loader: sculpted 3D socket housing with a breathing
/// warm electric-gold radial aura, sweeping golden arc ring, and four
/// sequentially illuminating socket dots. Replaces generic spinning loaders.
class SocketPulseLoader extends StatefulWidget {
  const SocketPulseLoader({
    super.key,
    this.size = Sizes.socketStage + Space.lg,
    this.label,
    this.showDots = true,
  });

  final double size;
  final String? label;
  final bool showDots;

  @override
  State<SocketPulseLoader> createState() => _SocketPulseLoaderState();
}

class _SocketPulseLoaderState extends State<SocketPulseLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: Motion.loaderOrbit,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _ctl.stop();
      _ctl.value = 0.5;
    } else if (!_ctl.isAnimating) {
      _ctl.repeat();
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
    final ringSize = widget.size + Space.lg + Space.sm;

    return Semantics(
      label: widget.label ?? CommonStrings.loading,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _ctl,
            builder: (context, child) {
              final t = _ctl.value;
              final pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2);
              final scale = context.reduceMotion ? 1.0 : 0.96 + (pulse * 0.05);
              return SizedBox(
                width: ringSize,
                height: ringSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: ringSize,
                      height: ringSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            glow.withValues(
                              alpha:
                                  Emphasis.faint +
                                  (pulse * Emphasis.glowSoft),
                            ),
                            glow.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                    CustomPaint(
                      size: Size.square(ringSize),
                      painter: _OrbitArcPainter(
                        progress: t,
                        color: c.primary,
                        trackColor: c.outlineVariant,
                      ),
                    ),
                    Transform.scale(scale: scale, child: child),
                  ],
                ),
              );
            },
            child: TactileSocketShowcase(
              state: SwitchState.on,
              size: widget.size,
            ),
          ),
          if (widget.showDots) ...[
            const SizedBox(height: Space.md),
            AnimatedBuilder(
              animation: _ctl,
              builder: (context, _) {
                final activeIdx = (_ctl.value * 4).floor() % 4;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: Space.sm),
                      _SeqDot(
                        lit: context.reduceMotion ? i < 3 : i == activeIdx,
                        glow: glow,
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
          if (widget.label != null) ...[
            const SizedBox(height: Space.smd),
            Text(
              widget.label!,
              textAlign: TextAlign.center,
              style: context.text.labelMedium?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SeqDot extends StatelessWidget {
  const _SeqDot({required this.lit, required this.glow});
  final bool lit;
  final Color glow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: context.reduceMotion ? Duration.zero : Motion.quick,
      width: lit ? Sizes.statusDot + Space.xs : Sizes.statusDot,
      height: Sizes.statusDot,
      decoration: BoxDecoration(
        color: lit ? c.primary : c.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Radii.chip),
        boxShadow: [
          if (lit)
            BoxShadow(
              color: glow.withValues(alpha: Emphasis.glowStrong),
              blurRadius: Space.sm,
            ),
        ],
      ),
    );
  }
}

class _OrbitArcPainter extends CustomPainter {
  _OrbitArcPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - Space.xs;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle track ring.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Sizes.hairline
        ..color = trackColor.withValues(alpha: Emphasis.disabled),
    );

    // Sweeping electric-gold energy arc.
    final startAngle = (progress * math.pi * 2) - (math.pi / 2);
    const sweepAngle = math.pi * 0.65;
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Sizes.progressStroke + Sizes.hairline
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          color.withValues(alpha: 0),
          color.withValues(alpha: Emphasis.rim),
          color,
        ],
        stops: const [0.0, 0.72, 1.0],
        transform: GradientRotation(startAngle),
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);
  }

  @override
  bool shouldRepaint(_OrbitArcPainter old) =>
      old.progress != progress || old.color != color;
}

/// Centred tactile socket loader with the semantic label "Loading".
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => Center(
    child: SocketPulseLoader(
      size: Sizes.socketStage + Space.sm,
      label: label,
    ),
  );
}
