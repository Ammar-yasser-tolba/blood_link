import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../screens/home/home_content.dart';

/// Hand-drawn versions of the four blood-bag illustrations in the design.
class BloodActivityIcon extends StatelessWidget {
  const BloodActivityIcon({
    super.key,
    required this.artwork,
    required this.width,
    required this.height,
  });

  final ActivityArtwork artwork;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _ActivityPainter(artwork: artwork)),
    );
  }
}

class _ActivityPainter extends CustomPainter {
  const _ActivityPainter({required this.artwork});

  final ActivityArtwork artwork;

  static const Color _red = AppColors.primary;
  static const Color _white = Colors.white;

  @override
  void paint(Canvas canvas, Size size) {
    switch (artwork) {
      case ActivityArtwork.bloodDonor:
        _paintDonor(canvas, size);
      case ActivityArtwork.bloodRecipient:
        _paintRecipient(canvas, size);
      case ActivityArtwork.createPost:
        _paintCreatePost(canvas, size);
      case ActivityArtwork.bloodGiven:
        _paintGiven(canvas, size);
    }
  }

  void _paintDonor(Canvas canvas, Size size) {
    final double sx = size.width / 36;
    final double sy = size.height / 34;
    canvas.save();
    canvas.scale(sx, sy);

    // Heart.
    final Path heart = Path()
      ..moveTo(13, 21)
      ..cubicTo(5, 15, 0.5, 10.5, 0.5, 6)
      ..cubicTo(0.5, 2, 4, -0.5, 7.5, 2.2)
      ..lineTo(13, 7)
      ..lineTo(18.5, 2.2)
      ..cubicTo(22, -0.5, 25.5, 2, 25.5, 6)
      ..cubicTo(25.5, 10.5, 21, 15, 13, 21)
      ..close();
    canvas.drawPath(
      heart,
      Paint()
        ..color = _red
        ..isAntiAlias = true,
    );

    // Collection bag hanging from the heart.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8.5, 20, 7.5, 10.5),
        const Radius.circular(2),
      ),
      Paint()..color = _red,
    );
    canvas.drawLine(
      const Offset(12.25, 21),
      const Offset(12.25, 25),
      Paint()
        ..color = _white
        ..strokeWidth = 1,
    );

    // Tube looping from the bag to the drop.
    final Path tube = Path()
      ..moveTo(12.5, 30.5)
      ..cubicTo(12.5, 34, 17, 34.5, 20, 33)
      ..cubicTo(24.5, 30.5, 23, 24, 25.5, 24);
    canvas.drawPath(
      tube,
      Paint()
        ..color = _red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    _paintSmallDrop(canvas, const Rect.fromLTWH(27, 25, 6.5, 8));
    canvas.restore();
  }

  void _paintRecipient(Canvas canvas, Size size) {
    final double sx = size.width / 20;
    final double sy = size.height / 34;
    canvas.save();
    canvas.scale(sx, sy);

    // Hanger.
    canvas.drawRect(const Rect.fromLTWH(9, 0, 2, 6), Paint()..color = _red);
    canvas.drawRect(const Rect.fromLTWH(6, 4, 8, 1.8), Paint()..color = _red);

    // Bag.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(1, 7, 18, 23),
        const Radius.circular(2),
      ),
      Paint()..color = _red,
    );

    // Plus sign.
    _paintPlus(canvas, const Offset(10, 14), 8, 2.4, _white);

    // Label.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 20.5, 10, 5.5),
        const Radius.circular(1),
      ),
      Paint()..color = _white,
    );
    canvas.drawRect(
      const Rect.fromLTWH(6, 22.6, 8, 1.2),
      Paint()..color = _red,
    );

    // Bottom tube.
    canvas.drawRect(const Rect.fromLTWH(9, 30, 2, 4), Paint()..color = _red);
    canvas.restore();
  }

  void _paintCreatePost(Canvas canvas, Size size) {
    final double sx = size.width / 30;
    final double sy = size.height / 32;
    canvas.save();
    canvas.scale(sx, sy);

    _paintDropPath(canvas, const Rect.fromLTWH(0, 6, 22, 26));
    _paintSmallDrop(canvas, const Rect.fromLTWH(23, 0, 7, 9));
    _paintPlus(canvas, const Offset(11, 21), 9, 2.6, _white);
    canvas.restore();
  }

  void _paintGiven(Canvas canvas, Size size) {
    final double sx = size.width / 20;
    final double sy = size.height / 34;
    canvas.save();
    canvas.scale(sx, sy);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(1, 2, 18, 25),
        const Radius.circular(4),
      ),
      Paint()..color = _red,
    );

    _paintDropPath(canvas, const Rect.fromLTWH(6, 9, 8, 11), color: _white);

    // Outlet and tube.
    canvas.drawRect(const Rect.fromLTWH(5, 27, 10, 1.8), Paint()..color = _red);
    final Path tube = Path()
      ..moveTo(10, 29.2)
      ..cubicTo(6, 31, 14, 32, 10, 34);
    canvas.drawPath(
      tube,
      Paint()
        ..color = _red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _paintDropPath(Canvas canvas, Rect rect, {Color color = _red}) {
    final double w = rect.width;
    final double h = rect.height;
    final Path path = Path()
      ..moveTo(rect.left + w * 0.5, rect.top)
      ..cubicTo(
        rect.left + w * 0.72,
        rect.top + h * 0.30,
        rect.right,
        rect.top + h * 0.50,
        rect.right,
        rect.top + h * 0.67,
      )
      ..cubicTo(
        rect.right,
        rect.top + h * 0.87,
        rect.left + w * 0.78,
        rect.bottom,
        rect.left + w * 0.5,
        rect.bottom,
      )
      ..cubicTo(
        rect.left + w * 0.22,
        rect.bottom,
        rect.left,
        rect.top + h * 0.87,
        rect.left,
        rect.top + h * 0.67,
      )
      ..cubicTo(
        rect.left,
        rect.top + h * 0.50,
        rect.left + w * 0.28,
        rect.top + h * 0.30,
        rect.left + w * 0.5,
        rect.top,
      )
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  void _paintSmallDrop(Canvas canvas, Rect rect) {
    _paintDropPath(canvas, rect);
  }

  void _paintPlus(
    Canvas canvas,
    Offset center,
    double length,
    double thickness,
    Color color,
  ) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    final double half = length / 2;
    canvas.drawLine(
      Offset(center.dx - half, center.dy),
      Offset(center.dx + half, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - half),
      Offset(center.dx, center.dy + half),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ActivityPainter oldDelegate) {
    return oldDelegate.artwork != artwork;
  }
}
