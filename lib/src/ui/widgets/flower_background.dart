import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_theme.dart';

class FlowerBackground extends StatelessWidget {
  const FlowerBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: CustomPaint(
        painter: _FlowerPatternPainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _FlowerPatternPainter extends CustomPainter {
  const _FlowerPatternPainter();

  static const List<_FlowerSpec> _flowers = <_FlowerSpec>[
    _FlowerSpec(0.08, 0.12, 22),
    _FlowerSpec(0.30, 0.22, 18),
    _FlowerSpec(0.80, 0.14, 24),
    _FlowerSpec(0.62, 0.30, 16),
    _FlowerSpec(0.16, 0.56, 26),
    _FlowerSpec(0.52, 0.50, 20),
    _FlowerSpec(0.88, 0.62, 18),
    _FlowerSpec(0.28, 0.78, 22),
    _FlowerSpec(0.70, 0.84, 24),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final petalPaint = Paint()
      ..color = AppColors.accent.withOpacity(0.10)
      ..style = PaintingStyle.fill;

    final centerPaint = Paint()
      ..color = AppColors.accentStrong.withOpacity(0.10)
      ..style = PaintingStyle.fill;

    final stemPaint = Paint()
      ..color = AppColors.border.withOpacity(0.26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final spec in _flowers) {
      final center = Offset(size.width * spec.dx, size.height * spec.dy);
      _drawFlower(
        canvas,
        center,
        spec.radius,
        petalPaint,
        centerPaint,
      );

      final stemPath = Path()
        ..moveTo(center.dx, center.dy + spec.radius * 0.55)
        ..quadraticBezierTo(
          center.dx - spec.radius * 0.4,
          center.dy + spec.radius * 1.25,
          center.dx + spec.radius * 0.1,
          center.dy + spec.radius * 1.8,
        );
      canvas.drawPath(stemPath, stemPaint);
    }
  }

  void _drawFlower(
    Canvas canvas,
    Offset center,
    double radius,
    Paint petalPaint,
    Paint centerPaint,
  ) {
    for (var index = 0; index < 5; index++) {
      final angle = (math.pi * 2 / 5) * index - math.pi / 2;
      final petalCenter = center +
          Offset(
            math.cos(angle) * radius * 0.62,
            math.sin(angle) * radius * 0.62,
          );

      canvas.save();
      canvas.translate(petalCenter.dx, petalCenter.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * 0.95,
          height: radius * 1.45,
        ),
        petalPaint,
      );
      canvas.restore();
    }

    canvas.drawCircle(center, radius * 0.28, centerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FlowerSpec {
  const _FlowerSpec(this.dx, this.dy, this.radius);

  final double dx;
  final double dy;
  final double radius;
}
