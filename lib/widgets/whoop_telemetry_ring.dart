/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/widgets/whoop_telemetry_ring.dart
 * Exact Purpose: WHOOP-style animated circular biometric telemetry ring using
 *   CustomPainter for Protection Score, Battery Level, and Safety Streaks.
 * Connected Files & Dependencies: wasl_theme.dart.
 * Key Widgets: WhoopTelemetryRing.
 * =============================================================================
 */

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/wasl_theme.dart';

class WhoopTelemetryRing extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final Color color;
  final double size;
  final double strokeWidth;
  final Widget centerChild;

  const WhoopTelemetryRing({
    super.key,
    required this.progress,
    required this.color,
    required this.centerChild,
    this.size = 110,
    this.strokeWidth = 9,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              color: color,
              strokeWidth: strokeWidth,
            ),
          ),
          centerChild,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final bgPaint = Paint()
      ..color = WaslColors.borderHairline
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
