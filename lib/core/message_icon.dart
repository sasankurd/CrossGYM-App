import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

/// A thin-line message glyph: a chamfered speech bubble with two text lines,
/// the shorter one in the accent color.
class MessageIcon extends StatelessWidget {
  const MessageIcon({super.key, this.size = 26, this.color, this.accent});

  final double size;
  final Color? color;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      size: Size.square(size),
      painter: _MessagePainter(
        color: color ?? scheme.onSurface,
        accent: accent ?? scheme.primary,
      ),
    );
  }
}

class _MessagePainter extends CustomPainter {
  const _MessagePainter({required this.color, required this.accent});

  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    Offset o(double x, double y) => Offset(x * s, y * s);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final bubble = Path()
      ..moveTo(7 * s, 3 * s)
      ..lineTo(17 * s, 3 * s)
      ..quadraticBezierTo(21 * s, 3 * s, 21 * s, 7 * s)
      ..lineTo(21 * s, 13 * s)
      ..quadraticBezierTo(21 * s, 17 * s, 17 * s, 17 * s)
      ..lineTo(10 * s, 17 * s)
      ..lineTo(7 * s, 20.5 * s)
      ..lineTo(7 * s, 17 * s)
      ..quadraticBezierTo(3 * s, 17 * s, 3 * s, 13 * s)
      ..lineTo(3 * s, 7 * s)
      ..quadraticBezierTo(3 * s, 3 * s, 7 * s, 3 * s);
    canvas.drawPath(bubble, stroke);
    canvas.drawLine(o(8, 8.5), o(16, 8.5), stroke);
    canvas.drawLine(o(8, 12), o(12.5, 12), stroke..color = accent);
  }

  @override
  bool shouldRepaint(_MessagePainter old) =>
      old.color != color || old.accent != accent;
}
