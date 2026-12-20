import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'gm_scaffold_bg.dart';

/// Glowing circular completion ring (`83% COMPLETED`) matching Command page 1.
class GmCompletionRing extends StatelessWidget {
  const GmCompletionRing({
    super.key,
    required this.percent,
    required this.completedLabel,
    this.size = 114,
  });

  final int percent;
  final String completedLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CompletionRingPainter(percent: percent),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$percent',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: GmColors.textPrimary,
                      height: 1.0,
                    ),
                  ),
                  const Text(
                    '%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: GmColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                completedLabel,
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: GmColors.sky,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletionRingPainter extends CustomPainter {
  const _CompletionRingPainter({required this.percent});

  final int percent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 14) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle track
    final trackPaint = Paint()
      ..color = const Color(0xFF17253B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.5;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = (percent.clamp(0, 100) / 100.0) * 2 * math.pi;
    const startAngle = -math.pi * 0.55;

    // Outer glow
    final glowPaint = Paint()
      ..color = GmColors.sky.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawArc(rect, startAngle, sweep, false, glowPaint);

    // Main cyan arc
    final arcPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          Color(0xFF0EA5E9),
          Color(0xFF38BDF8),
          Color(0xFF7DD3FC),
          Color(0xFF38BDF8),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _CompletionRingPainter oldDelegate) =>
      oldDelegate.percent != percent;
}

/// 3-curve Bezier spline chart for Imtithal, Cahiziye, and Q&Q trends.
class GmProgramSplineChart extends StatelessWidget {
  const GmProgramSplineChart({
    super.key,
    required this.imtithalPercent,
    required this.cahiziyePercent,
    required this.qAndQPercent,
  });

  final int imtithalPercent;
  final int cahiziyePercent;
  final int qAndQPercent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 82,
      child: Row(
        children: [
          Expanded(
            child: CustomPaint(
              size: const Size(double.infinity, 82),
              painter: _SplineChartPainter(
                imtithal: imtithalPercent / 100.0,
                cahiziye: cahiziyePercent / 100.0,
                qAndQ: qAndQPercent / 100.0,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$imtithalPercent%',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: GmColors.sky,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$cahiziyePercent%',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: GmColors.emerald,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$qAndQPercent%',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: GmColors.amber,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SplineChartPainter extends CustomPainter {
  const _SplineChartPainter({
    required this.imtithal,
    required this.cahiziye,
    required this.qAndQ,
  });

  final double imtithal;
  final double cahiziye;
  final double qAndQ;

  @override
  void paint(Canvas canvas, Size size) {
    _drawCurve(
      canvas,
      size,
      color: GmColors.sky,
      startY: 0.62,
      midY: 0.34,
      endY: (1.0 - imtithal).clamp(0.10, 0.45),
    );
    _drawCurve(
      canvas,
      size,
      color: GmColors.emerald,
      startY: 0.78,
      midY: 0.47,
      endY: (1.0 - cahiziye).clamp(0.20, 0.60),
    );
    _drawCurve(
      canvas,
      size,
      color: GmColors.amber,
      startY: 0.88,
      midY: 0.58,
      endY: (1.0 - qAndQ).clamp(0.32, 0.75),
    );
  }

  void _drawCurve(
    Canvas canvas,
    Size size, {
    required Color color,
    required double startY,
    required double midY,
    required double endY,
  }) {
    final path = Path()
      ..moveTo(0, size.height * startY)
      ..cubicTo(
        size.width * 0.32,
        size.height * (startY - 0.14),
        size.width * 0.58,
        size.height * midY,
        size.width,
        size.height * endY,
      );

    final glow = Paint()
      ..color = color.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(path, glow);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _SplineChartPainter oldDelegate) =>
      oldDelegate.imtithal != imtithal ||
      oldDelegate.cahiziye != cahiziye ||
      oldDelegate.qAndQ != qAndQ;
}
