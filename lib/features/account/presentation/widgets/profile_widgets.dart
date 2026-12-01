import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';

/// Pale circular avatar with the red person outline from the profile design.
class ProfileAvatar extends StatelessWidget {
  final double size;

  /// Optional content replacing the default person outline, e.g. a blood icon
  /// used by the Basic Information step.
  final Widget? child;

  const ProfileAvatar({
    super.key,
    this.size = 96,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = BlColors.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.avatarFallback,
        shape: BoxShape.circle,
      ),
      child:
          child ??
          CustomPaint(
            size: Size.square(size * 0.348),
            painter: _PersonOutlinePainter(color: c.crimson),
          ),
    );
  }
}

/// Draws the open-shoulder person outline used in the avatar.
class _PersonOutlinePainter extends CustomPainter {
  final Color color;

  const _PersonOutlinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Head.
    canvas.drawCircle(const Offset(12, 6.2), 5, paint);

    // Shoulders: a semicircle with open ends, as in the reference image.
    final shoulders = Path()
      ..addArc(
        Rect.fromCircle(center: const Offset(12, 22.4), radius: 9),
        math.pi,
        math.pi,
      );
    canvas.drawPath(shoulders, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PersonOutlinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
