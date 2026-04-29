import 'dart:math' as math;

import 'package:flutter/material.dart';

enum MedicalBackgroundIntensity { subtle, medium, hero }

class AnimatedMedicalBackground extends StatefulWidget {
  const AnimatedMedicalBackground({required this.intensity, super.key});

  final MedicalBackgroundIntensity intensity;

  @override
  State<AnimatedMedicalBackground> createState() =>
      _AnimatedMedicalBackgroundState();
}

class _AnimatedMedicalBackgroundState extends State<AnimatedMedicalBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _alphaMultiplier {
    switch (widget.intensity) {
      case MedicalBackgroundIntensity.subtle:
        return 0.6;
      case MedicalBackgroundIntensity.medium:
        return 0.85;
      case MedicalBackgroundIntensity.hero:
        return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _MedicalBackgroundPainter(
                progress: _controller.value,
                alphaMultiplier: _alphaMultiplier,
              ),
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }
}

class _MedicalBackgroundPainter extends CustomPainter {
  const _MedicalBackgroundPainter({
    required this.progress,
    required this.alphaMultiplier,
  });

  final double progress;
  final double alphaMultiplier;

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..color = const Color(
        0xFF86FFF2,
      ).withValues(alpha: 0.08 * alphaMultiplier)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);

    final orbitalPaint = Paint()
      ..color = const Color(
        0xFFFFFFFF,
      ).withValues(alpha: 0.07 * alphaMultiplier)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final crossPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.1 * alphaMultiplier)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final t = progress * math.pi * 2;

    final c1 = Offset(
      size.width * 0.18 + math.sin(t * 0.9) * 10,
      size.height * 0.23 + math.cos(t * 1.2) * 12,
    );
    final c2 = Offset(
      size.width * 0.82 + math.cos(t * 0.8) * 12,
      size.height * 0.74 + math.sin(t) * 12,
    );
    final c3 = Offset(
      size.width * 0.76 + math.sin(t * 1.4) * 8,
      size.height * 0.2 + math.cos(t * 1.1) * 9,
    );

    canvas.drawCircle(c1, size.shortestSide * 0.19, glowPaint);
    canvas.drawCircle(c2, size.shortestSide * 0.16, glowPaint);
    canvas.drawCircle(c3, size.shortestSide * 0.11, glowPaint);

    canvas.drawCircle(
      Offset(size.width * 0.22, size.height * 0.7),
      44 + math.sin(t * 1.3) * 6,
      orbitalPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.28),
      31 + math.cos(t * 1.1) * 4,
      orbitalPaint,
    );

    _drawMedicalCross(
      canvas,
      Offset(size.width * 0.12, size.height * 0.55),
      10,
      crossPaint,
      t * 0.4,
    );
    _drawMedicalCross(
      canvas,
      Offset(size.width * 0.87, size.height * 0.46),
      12,
      crossPaint,
      -t * 0.35,
    );
    _drawMedicalCross(
      canvas,
      Offset(size.width * 0.64, size.height * 0.86),
      9,
      crossPaint,
      t * 0.3,
    );
  }

  void _drawMedicalCross(
    Canvas canvas,
    Offset center,
    double halfSize,
    Paint paint,
    double rotation,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.drawLine(Offset(-halfSize, 0), Offset(halfSize, 0), paint);
    canvas.drawLine(Offset(0, -halfSize), Offset(0, halfSize), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MedicalBackgroundPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.alphaMultiplier != alphaMultiplier;
  }
}
