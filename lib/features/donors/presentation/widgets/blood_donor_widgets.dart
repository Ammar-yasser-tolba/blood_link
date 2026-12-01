import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';

/// Red outlined blood drop with the blood group written inside.
///
/// The design uses a custom blood-bag/drop artwork that is not available as an
/// asset; this painter is the closest reusable stand-in.
class BloodGroupDrop extends StatelessWidget {
  final String bloodGroup;

  /// Optional overrides for designs using a solid drop instead of the old
  /// outlined one, or a different drop size. Defaults keep the Blood Donar
  /// avatar exactly as before.
  final double width;
  final double height;
  final bool filled;
  final Color? color;
  final Color? textColor;
  final double textSize;

  const BloodGroupDrop({
    super.key,
    required this.bloodGroup,
    this.width = 40,
    this.height = 52,
    this.filled = false,
    this.color,
    this.textColor,
    this.textSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final Color dropColor = color ?? c.crimson;
    final Color labelColor = textColor ?? dropColor;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BloodDropPainter(
                color: dropColor,
                strokeWidth: 1.6,
                filled: filled,
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.2),
            child: SizedBox(
              width: width - 6,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    bloodGroup,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: textSize,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BloodDropPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final bool filled;

  const _BloodDropPainter({
    required this.color,
    required this.strokeWidth,
    this.filled = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final width = size.width;
    final height = size.height;
    final inset = strokeWidth / 2;
    final right = width - inset;
    final bottom = height - inset;

    final path = Path()
      ..moveTo(width / 2, inset)
      ..cubicTo(width * 0.82, height * 0.30, right, height * 0.54, right,
          height * 0.68)
      ..cubicTo(right, height * 0.88, width * 0.73, bottom, width / 2, bottom)
      ..cubicTo(width * 0.27, bottom, inset, height * 0.88, inset,
          height * 0.68)
      ..cubicTo(inset, height * 0.54, width * 0.18, height * 0.30, width / 2,
          inset)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BloodDropPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.filled != filled;
  }
}

