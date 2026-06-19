import 'package:flutter/material.dart';

/// Paints a semi-transparent overlay with an oval cutout to guide face placement.
class FaceOverlayPainter extends CustomPainter {
  final Color overlayColor;
  final Color borderColor;
  final double strokeWidth;

  const FaceOverlayPainter({
    required this.overlayColor,
    required this.borderColor,
    this.strokeWidth = 3.5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ovalRect = _ovalRect(size);

    // Dark overlay with oval hole via even-odd fill rule
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(overlayPath, Paint()..color = overlayColor);

    // Animated border around the oval
    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  Rect _ovalRect(Size size) {
    final ovalWidth = size.width * 0.68;
    final ovalHeight = ovalWidth * 1.35;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.44),
      width: ovalWidth,
      height: ovalHeight,
    );
  }

  @override
  bool shouldRepaint(FaceOverlayPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.overlayColor != overlayColor;
}
