import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_theme.dart';

/// Animated EMAAR brand scanning HUD matching the web command center.
class BrandHud extends StatefulWidget {
  const BrandHud({
    super.key,
    required this.size,
  });

  final double size;

  @override
  State<BrandHud> createState() => _BrandHudState();
}

class _BrandHudState extends State<BrandHud> with TickerProviderStateMixin {
  late final AnimationController _sweepController;
  late final AnimationController _ticksController;
  late final AnimationController _breatheController;
  late final AnimationController _pingController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    _ticksController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 120),
    );
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    _pingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _sweepController.stop();
      _ticksController.stop();
      _breatheController.stop();
      _pingController.stop();
    } else {
      if (!_sweepController.isAnimating) _sweepController.repeat();
      if (!_ticksController.isAnimating) _ticksController.repeat();
      if (!_breatheController.isAnimating) {
        _breatheController.repeat(reverse: true);
      }
      if (!_pingController.isAnimating) _pingController.repeat();
    }
  }

  @override
  void dispose() {
    _sweepController.dispose();
    _ticksController.dispose();
    _breatheController.dispose();
    _pingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final size = widget.size;

    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Soft radial sky-blue halo
            Container(
              width: size * 1.12,
              height: size * 1.12,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Color(0x1A38BDF8),
                    Color(0x0838BDF8),
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.45, 0.72],
                ),
              ),
            ),

            // Breathing translucent EMAAR emblem
            AnimatedBuilder(
              animation: _breatheController,
              builder: (context, child) {
                final opacity = reduceMotion
                    ? 0.12
                    : 0.09 + (_breatheController.value * 0.06);
                return Opacity(opacity: opacity, child: child);
              },
              child: SvgPicture.asset(
                'assets/images/emaar-logo.svg',
                width: size * 0.86,
                height: size * 0.86,
                colorFilter: const ColorFilter.mode(
                  AppColors.accentSky,
                  BlendMode.srcIn,
                ),
              ),
            ),

            // Rotating radar sweep + ticks + pings
            AnimatedBuilder(
              animation: Listenable.merge([
                _sweepController,
                _ticksController,
                _pingController,
              ]),
              builder: (context, _) {
                return CustomPaint(
                  size: Size.square(size),
                  painter: _BrandHudPainter(
                    sweepProgress: reduceMotion ? 0 : _sweepController.value,
                    ticksProgress: reduceMotion ? 0 : _ticksController.value,
                    pingProgress: reduceMotion ? 0 : _pingController.value,
                    reduceMotion: reduceMotion,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandHudPainter extends CustomPainter {
  const _BrandHudPainter({
    required this.sweepProgress,
    required this.ticksProgress,
    required this.pingProgress,
    required this.reduceMotion,
  });

  final double sweepProgress;
  final double ticksProgress;
  final double pingProgress;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // 1. Conic radar sweep
    if (!reduceMotion) {
      final sweepAngle = sweepProgress * 2 * math.pi;
      final sweepRect = Rect.fromCircle(center: center, radius: radius);
      final sweepPaint = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          transform: GradientRotation(sweepAngle - math.pi / 2),
          colors: const [
            Colors.transparent,
            Colors.transparent,
            Color(0x0D38BDF8),
            Color(0x2838BDF8),
            Colors.transparent,
          ],
          stops: const [0.0, 0.82, 0.91, 0.995, 1.0],
        ).createShader(sweepRect);
      canvas.drawCircle(center, radius, sweepPaint);
    }

    // 2. Expanding radar ping circles (two waves, half-phase apart)
    if (!reduceMotion) {
      _drawPing(canvas, center, radius, pingProgress);
      _drawPing(canvas, center, radius, (pingProgress + 0.5) % 1.0);
    }

    // 3. Rotating outer ring & compass ticks
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(ticksProgress * 2 * math.pi);

    final ringRadius = radius * 0.988;
    final outerRingPaint = Paint()
      ..color = AppColors.accentSky.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(Offset.zero, ringRadius, outerRingPaint);

    final majorTickPaint = Paint()
      ..color = AppColors.accentSky.withValues(alpha: 0.48)
      ..strokeWidth = 1;
    final minorTickPaint = Paint()
      ..color = AppColors.accentSky.withValues(alpha: 0.20)
      ..strokeWidth = 1;

    final scale = radius / 500.0;
    for (int deg = 0; deg < 360; deg += 2) {
      final rad = deg * math.pi / 180.0;
      final isMajor30 = deg % 30 == 0;
      final isMajor5 = deg % 10 == 0;
      final len = (isMajor30 ? 18.0 : (isMajor5 ? 10.0 : 4.5)) * scale;
      final paint = isMajor5 ? majorTickPaint : minorTickPaint;

      final p1 = Offset(
        math.sin(rad) * ringRadius,
        -math.cos(rad) * ringRadius,
      );
      final p2 = Offset(
        math.sin(rad) * (ringRadius - len),
        -math.cos(rad) * (ringRadius - len),
      );
      canvas.drawLine(p1, p2, paint);
    }
    canvas.restore();

    // 4. Static cardinal crosshairs
    final crossPaint = Paint()
      ..color = AppColors.accentSkyLight.withValues(alpha: 0.55)
      ..strokeWidth = 1.4;
    final inner = radius * 0.952;
    final outer = radius * 0.988;
    canvas.drawLine(
      Offset(center.dx, center.dy - outer),
      Offset(center.dx, center.dy - inner),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy + inner),
      Offset(center.dx, center.dy + outer),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx - outer, center.dy),
      Offset(center.dx - inner, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx + inner, center.dy),
      Offset(center.dx + outer, center.dy),
      crossPaint,
    );
  }

  void _drawPing(Canvas canvas, Offset center, double maxRadius, double t) {
    final eased = Curves.easeOut.transform(t);
    final pingRadius = maxRadius * (0.62 + 0.42 * eased);
    final opacity = (1.0 - eased) * 0.38;
    if (opacity <= 0.005) return;

    final paint = Paint()
      ..color = AppColors.accentSky.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, pingRadius, paint);
  }

  @override
  bool shouldRepaint(covariant _BrandHudPainter oldDelegate) {
    return oldDelegate.sweepProgress != sweepProgress ||
        oldDelegate.ticksProgress != ticksProgress ||
        oldDelegate.pingProgress != pingProgress ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}
