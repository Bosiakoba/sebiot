import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../domain/entities/socket_unit.dart';
import 'theme_access.dart';

/// A sculpted 3D tactile smart socket medallion inspired by matte ceramic
/// hardware with a warm radial ambient glow when confirmed ON.
class TactileSocketVisual extends StatelessWidget {
  const TactileSocketVisual({
    super.key,
    required this.state,
    this.pending = false,
    this.size = Sizes.socketMini,
    this.badge,
    this.onTap,
  });

  final SwitchState state;
  final bool pending;
  final double size;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tactile = context.tactile;
    final status = context.status;
    final on = state == SwitchState.on;
    final glowColor = pending
        ? status.pending
        : on
        ? tactile.glowActive
        : context.colors.outlineVariant;
    final glowAlpha = pending
        ? Emphasis.glowStrong
        : on
        ? Emphasis.glowStrong
        : 0.0;
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;

    Widget face = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          if (glowAlpha > 0)
            BoxShadow(
              color: glowColor.withValues(alpha: glowAlpha),
              blurRadius: size * 0.45,
              spreadRadius: Sizes.glowSpread * 0.5,
            ),
        ],
      ),
      child: CustomPaint(
        painter: _SocketFacePainter(
          tactile: tactile,
          ringColor: pending
              ? status.pending
              : on
              ? tactile.glowActive
              : context.colors.outlineVariant,
          lit: on || pending,
          pending: pending,
        ),
      ),
    );

    if (badge != null) {
      face = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          face,
          const SizedBox(height: Space.xs),
          Text(
            badge!,
            style: context.text.labelSmall?.copyWith(
              color: on ? context.colors.primary : context.colors.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    if (onTap == null) return ExcludeSemantics(child: face);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.card),
      child: Padding(padding: const EdgeInsets.all(Space.xs), child: face),
    );
  }
}

class _SocketFacePainter extends CustomPainter {
  _SocketFacePainter({
    required this.tactile,
    required this.ringColor,
    required this.lit,
    required this.pending,
  });

  final TactileColors tactile;
  final Color ringColor;
  final bool lit;
  final bool pending;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;

    // Outer ceramic/metallic bezel with vertical light falloff.
    final bezelRect = Rect.fromCircle(center: center, radius: radius);
    final bezelPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [tactile.socketBodyTop, tactile.socketBodyBottom],
      ).createShader(bezelRect);
    canvas.drawCircle(center, radius, bezelPaint);

    // Subtle specular rim highlight at the top edge.
    canvas.drawCircle(
      center,
      radius - Sizes.hairline * 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Sizes.hairline
        ..color = tactile.socketRimHighlight.withValues(alpha: Emphasis.rim),
    );

    // Recessed inner circular dish.
    final dishRadius = radius * 0.76;
    final dishRect = Rect.fromCircle(center: center, radius: dishRadius);
    final dishPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.25),
        radius: 0.9,
        colors: [tactile.socketDishInner, tactile.socketDishOuter],
      ).createShader(dishRect);
    canvas.drawCircle(center, dishRadius, dishPaint);

    // Status accent ring around the recessed dish.
    canvas.drawCircle(
      center,
      dishRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lit ? Sizes.spinnerStroke : Sizes.hairline
        ..color = lit
            ? ringColor
            : ringColor.withValues(alpha: Emphasis.disabled),
    );

    // Twin live/neutral pin apertures.
    final pinOffset = radius * 0.28;
    final pinRadius = radius * 0.115;
    final pinPaint = Paint()..color = tactile.socketPinHole;
    canvas.drawCircle(
      Offset(center.dx - pinOffset, center.dy + radius * 0.04),
      pinRadius,
      pinPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + pinOffset, center.dy + radius * 0.04),
      pinRadius,
      pinPaint,
    );

    // Top earth / power LED indicator dot.
    final ledRadius = radius * 0.095;
    final ledCenter = Offset(center.dx, center.dy - radius * 0.34);
    canvas.drawCircle(
      ledCenter,
      ledRadius,
      Paint()
        ..color = lit
            ? ringColor
            : tactile.socketPinHole.withValues(alpha: Emphasis.disabled),
    );
    if (lit && !pending) {
      canvas.drawCircle(
        ledCenter,
        ledRadius * 2.0,
        Paint()..color = ringColor.withValues(alpha: Emphasis.glowSoft),
      );
    }
  }

  @override
  bool shouldRepaint(_SocketFacePainter old) =>
      old.lit != lit ||
      old.pending != pending ||
      old.ringColor != ringColor ||
      old.tactile != tactile;
}

/// Large sculpted square-rounded ceramic smart socket body directly inspired
/// by the reference smart-plug hero visual, complete with recessed circular
/// socket dish, bevel lighting, twin pin apertures, and live warm radial aura.
class TactileSocketShowcase extends StatelessWidget {
  const TactileSocketShowcase({
    super.key,
    required this.state,
    this.pending = false,
    this.fault = false,
    this.size = Sizes.socketShowcase,
  });

  final SwitchState state;
  final bool pending;
  final bool fault;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tactile = context.tactile;
    final status = context.status;
    final on = state == SwitchState.on;
    final lit = on || pending || fault;
    final glowColor = fault
        ? tactile.glowFault
        : pending
        ? status.pending
        : tactile.glowActive;
    final duration = context.reduceMotion ? Duration.zero : Motion.settle;

    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.sheet),
          boxShadow: [
            if (lit)
              BoxShadow(
                color: glowColor.withValues(alpha: Emphasis.glowStrong),
                blurRadius: size * 0.45,
                spreadRadius: Sizes.glowSpread,
              ),
          ],
        ),
        child: CustomPaint(
          painter: _ShowcaseHousingPainter(
            tactile: tactile,
            ringColor: lit ? glowColor : context.colors.outlineVariant,
            lit: lit,
            pending: pending,
          ),
        ),
      ),
    );
  }
}

class _ShowcaseHousingPainter extends CustomPainter {
  _ShowcaseHousingPainter({
    required this.tactile,
    required this.ringColor,
    required this.lit,
    required this.pending,
  });

  final TactileColors tactile;
  final Color ringColor;
  final bool lit;
  final bool pending;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(Radii.sheet),
    );

    // Sculpted ceramic housing with soft vertical shading.
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tactile.socketBodyTop, tactile.socketBodyBottom],
        ).createShader(rect),
    );

    // Subtle specular top highlight border.
    canvas.drawRRect(
      outer.deflate(Sizes.hairline),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Sizes.hairline * 1.4
        ..color = tactile.socketRimHighlight.withValues(alpha: Emphasis.rim),
    );

    final center = Offset(size.width / 2, size.height * 0.48);
    final dishRadius = size.shortestSide * 0.36;
    final dishRect = Rect.fromCircle(center: center, radius: dishRadius);

    // Outer recessed bevel ring.
    canvas.drawCircle(
      center,
      dishRadius + Space.xs,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tactile.socketDishOuter, tactile.socketRimHighlight],
        ).createShader(
          Rect.fromCircle(center: center, radius: dishRadius + Space.xs),
        ),
    );

    // Inner recessed circular socket dish.
    canvas.drawCircle(
      center,
      dishRadius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.25),
          radius: 0.95,
          colors: [tactile.socketDishInner, tactile.socketDishOuter],
        ).createShader(dishRect),
    );

    // Glowing status ring on dish edge when active.
    if (lit) {
      canvas.drawCircle(
        center,
        dishRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = Sizes.progressStroke
          ..color = ringColor.withValues(alpha: Emphasis.rim),
      );
    }

    // Twin pin holes.
    final pinOffset = dishRadius * 0.42;
    final pinRadius = dishRadius * 0.145;
    final pinPaint = Paint()..color = tactile.socketPinHole;
    canvas.drawCircle(
      Offset(center.dx - pinOffset, center.dy + dishRadius * 0.04),
      pinRadius,
      pinPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + pinOffset, center.dy + dishRadius * 0.04),
      pinRadius,
      pinPaint,
    );

    // Top earth/status LED indicator.
    final ledCenter = Offset(center.dx, center.dy - dishRadius * 0.56);
    final ledRadius = dishRadius * 0.11;
    if (lit && !pending) {
      canvas.drawCircle(
        ledCenter,
        ledRadius * 2.4,
        Paint()..color = ringColor.withValues(alpha: Emphasis.glowSoft),
      );
    }
    canvas.drawCircle(
      ledCenter,
      ledRadius,
      Paint()
        ..color = lit
            ? ringColor
            : tactile.socketPinHole.withValues(alpha: Emphasis.disabled),
    );
  }

  @override
  bool shouldRepaint(_ShowcaseHousingPainter old) =>
      old.lit != lit ||
      old.pending != pending ||
      old.ringColor != ringColor ||
      old.tactile != tactile;
}
