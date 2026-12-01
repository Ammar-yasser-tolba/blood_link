import 'package:flutter/material.dart';

/// A classic blood-drop silhouette with optional text inside it.
class BloodDrop extends StatelessWidget {
  const BloodDrop({
    super.key,
    required this.width,
    required this.height,
    required this.color,
    this.label,
    this.labelStyle,
  });

  final double width;
  final double height;
  final Color color;
  final String? label;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: Size(width, height),
            painter: _DropletPainter(color: color),
          ),
          if (label != null)
            Positioned(
              bottom: height * 0.19,
              // Group labels (B+, A-, O-) must never mirror in RTL —
              // force LTR so "+" never jumps before the letter.
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(label!, style: labelStyle),
              ),
            ),
        ],
      ),
    );
  }
}

class _DropletPainter extends CustomPainter {
  const _DropletPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Path path = Path()
      ..moveTo(w * 0.5, 0)
      ..cubicTo(w * 0.72, h * 0.30, w, h * 0.50, w, h * 0.67)
      ..cubicTo(w, h * 0.87, w * 0.78, h, w * 0.5, h)
      ..cubicTo(w * 0.22, h, 0, h * 0.87, 0, h * 0.67)
      ..cubicTo(0, h * 0.50, w * 0.28, h * 0.30, w * 0.5, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _DropletPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
