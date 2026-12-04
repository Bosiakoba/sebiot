import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';

/// A smooth trace of recent whole-board power with gradient area fill and
/// glowing live endpoint. Decorative context only; the figure above it is
/// the reading.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    required this.baseline,
  });

  final List<double> values;
  final Color color;
  final Color baseline;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Sizes.sparklineHeight,
    width: double.infinity,
    child: CustomPaint(painter: _SparkPainter(values, color, baseline)),
  );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.baseline);
  final List<double> values;
  final Color color;
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..color = baseline
      ..strokeWidth = Sizes.hairline;
    canvas.drawLine(
      Offset(0, size.height - Sizes.hairline),
      Offset(size.width, size.height - Sizes.hairline),
      base,
    );
    if (values.length < 2) return;
    final top = values.reduce((a, b) => a > b ? a : b);
    final maxV = top <= 0 ? 1.0 : top * 1.15;
    final dx = size.width / (values.length - 1);
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          dx * i,
          size.height -
              Space.xs -
              (values[i] / maxV) * (size.height - Space.sm),
        ),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: Emphasis.glowSoft),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = Sizes.progressStroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    final last = points.last;
    canvas.drawCircle(
      last,
      Space.sm,
      Paint()..color = color.withValues(alpha: Emphasis.glowSoft),
    );
    canvas.drawCircle(last, Space.xs, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.values != values || old.color != color;
}
