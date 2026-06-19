import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Paints the liveness detection overlay:
/// - Semi-transparent background with oval face cutout
/// - Sweeping progress arc around the oval
/// - Scanner corner brackets
/// - Dim base oval border
class FaceOverlayPainter extends CustomPainter {
  final Color overlayColor;
  final Color borderColor;

  /// 0.0 → 1.0: how much of the arc is filled (completed challenges / total)
  final double progress;

  /// 0.0 → 1.0: drives border opacity for pulse effect
  final double pulseValue;

  const FaceOverlayPainter({
    required this.overlayColor,
    required this.borderColor,
    required this.progress,
    this.pulseValue = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final oval = _ovalRect(size);

    _drawOverlay(canvas, size, oval);
    _drawBaseOval(canvas, oval);
    _drawProgressArc(canvas, oval);
    _drawCornerBrackets(canvas, oval);
  }

  void _drawOverlay(Canvas canvas, Size size, Rect oval) {
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(oval)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = overlayColor);
  }

  void _drawBaseOval(Canvas canvas, Rect oval) {
    canvas.drawOval(
      oval,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawProgressArc(Canvas canvas, Rect oval) {
    if (progress <= 0) return;
    canvas.drawArc(
      oval,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = borderColor.withValues(alpha: pulseValue)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawCornerBrackets(Canvas canvas, Rect oval) {
    final paint = Paint()
      ..color = borderColor.withValues(alpha: pulseValue * 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final rect = oval.inflate(10);
    const len = 26.0;
    const r = 6.0;

    _drawBracket(canvas, paint, rect.topLeft, len, r, 1, 1);
    _drawBracket(canvas, paint, rect.topRight, len, r, -1, 1);
    _drawBracket(canvas, paint, rect.bottomLeft, len, r, 1, -1);
    _drawBracket(canvas, paint, rect.bottomRight, len, r, -1, -1);
  }

  void _drawBracket(
    Canvas canvas,
    Paint paint,
    Offset corner,
    double len,
    double r,
    double dx,
    double dy,
  ) {
    final h = corner + Offset(dx * r, 0);
    final v = corner + Offset(0, dy * r);

    canvas.drawLine(h, h + Offset(dx * len, 0), paint);
    canvas.drawLine(v, v + Offset(0, dy * len), paint);

    final arcRect = Rect.fromCenter(
      center: corner + Offset(dx * r, dy * r),
      width: r * 2,
      height: r * 2,
    );
    final startAngle =
        (dx == 1 ? math.pi : 0.0) + (dy == 1 ? 0.0 : math.pi / 2);
    canvas.drawArc(arcRect, startAngle, math.pi / 2 * dx * dy, false, paint);
  }

  Rect _ovalRect(Size size) {
    final w = size.width * 0.68;
    final h = w * 1.35;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.44),
      width: w,
      height: h,
    );
  }

  @override
  bool shouldRepaint(FaceOverlayPainter old) =>
      old.borderColor != borderColor ||
      old.overlayColor != overlayColor ||
      old.progress != progress ||
      old.pulseValue != pulseValue;
}
