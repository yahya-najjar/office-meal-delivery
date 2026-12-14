import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Custom crisp vector icon for a rolled Falafel Wrap sandwich (used for ديبو).
class FalafelWrapIcon extends StatelessWidget {
  final Color color;
  final double size;

  const FalafelWrapIcon({
    super.key,
    required this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _FalafelWrapPainter(color),
      ),
    );
  }
}

class _FalafelWrapPainter extends CustomPainter {
  final Color color;

  _FalafelWrapPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 5.5);
    canvas.translate(-size.width / 2, -size.height / 2);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // Top peeking falafel balls (3 little circles at top of wrap)
    canvas.drawCircle(Offset(9.4 * s, 5.8 * s), 2.0 * s, fillPaint);
    canvas.drawCircle(Offset(14.5 * s, 5.9 * s), 1.9 * s, fillPaint);
    canvas.drawCircle(Offset(12.0 * s, 4.6 * s), 2.1 * s, fillPaint);

    // Rolled pita wrap body (tapered cylinder with rounded bottom)
    final body = Path()
      ..moveTo(6.6 * s, 7.6 * s)
      ..quadraticBezierTo(12.0 * s, 9.6 * s, 17.4 * s, 7.6 * s)
      ..lineTo(15.6 * s, 19.6 * s)
      ..quadraticBezierTo(12.0 * s, 21.8 * s, 8.4 * s, 19.6 * s)
      ..close();
    canvas.drawPath(body, strokePaint);

    // Diagonal pita fold lines inside wrap
    canvas.drawLine(Offset(7.4 * s, 11.4 * s), Offset(16.6 * s, 9.6 * s), strokePaint);
    canvas.drawLine(Offset(7.9 * s, 15.2 * s), Offset(16.1 * s, 13.4 * s), strokePaint);

    // Bottom wrapper sleeve fill accent
    final sleeve = Path()
      ..moveTo(7.9 * s, 15.2 * s)
      ..lineTo(16.1 * s, 13.4 * s)
      ..lineTo(15.6 * s, 19.6 * s)
      ..quadraticBezierTo(12.0 * s, 21.8 * s, 8.4 * s, 19.6 * s)
      ..close();
    canvas.drawPath(
      sleeve,
      Paint()
        ..color = color.withValues(alpha: 0.32)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FalafelWrapPainter oldDelegate) =>
      oldDelegate.color != color;
}
