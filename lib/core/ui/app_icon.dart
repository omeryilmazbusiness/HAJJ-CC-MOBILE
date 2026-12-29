import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

import '../theme/app_theme.dart';
import 'icon_data.dart';
import 'motion.dart';

final Map<String, Path> _cache = {};

/// Parses SVG path data once.
Path svgPath(String data) => _cache[data] ??= () {
  final proxy = _PathProxy();
  writeSvgPathDataToPath(data, proxy);
  return proxy.path;
}();

class _PathProxy extends PathProxy {
  final path = Path();

  @override
  void close() => path.close();
  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

/// The first [t] of every line in [path].
Path trimmed(Path path, double t) {
  if (t >= 1) return path;
  final out = Path();
  for (final m in path.computeMetrics()) {
    out.addPath(m.extractPath(0, m.length * t), Offset.zero);
  }
  return out;
}

/// An icon of the HAJJ 360 family.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.name, {
    super.key,
    this.size = 24,
    this.color,
    this.turn = false,
    this.draw = false,
  });

  final String name;
  final double size;
  final Color? color;

  /// Mirrors the icon in Arabic (arrows).
  final bool turn;

  /// Draws the line in when the icon appears.
  final bool draw;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? AppColors.text;
    final data = iconData[name]!;
    Widget icon(double t) =>
        CustomPaint(size: Size.square(size), painter: _IconPainter(data, c, t));
    Widget child = draw
        ? Enter(
            delay: const Duration(milliseconds: 180),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOutCubic,
            builder: (_, a, _) =>
                AnimatedBuilder(animation: a, builder: (_, _) => icon(a.value)),
          )
        : icon(1);
    if (turn && Directionality.of(context) == TextDirection.rtl) {
      child = Transform.flip(flipX: true, child: child);
    }
    return ExcludeSemantics(child: child);
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.data, this.color, this.t);

  final ({String d, String? f}) data;
  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final f = data.f;
    if (f != null) {
      canvas.drawPath(
        svgPath(f),
        Paint()..color = color.withValues(alpha: color.a * .22 * t),
      );
    }
    canvas.drawPath(
      trimmed(svgPath(data.d), t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width > 30 ? 1.3 : 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.data != data || old.color != color || old.t != t;
}

/// The mark: a tent under the full circle of the service.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 30, this.draw = false});

  final double size;
  final bool draw;

  @override
  Widget build(BuildContext context) => draw
      ? Enter(
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeInOutCubic,
          builder: (_, a, _) => AnimatedBuilder(
            animation: a,
            builder: (_, _) => CustomPaint(
              size: Size.square(size),
              painter: _MarkPainter(a.value),
            ),
          ),
        )
      : CustomPaint(size: Size.square(size), painter: const _MarkPainter(1));
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        trimmed(svgPath('M20.8 3.9A13 13 0 1 0 27.9 11'), t),
        line..color = AppColors.sky,
      )
      ..drawCircle(
        const Offset(25.1, 6.7),
        1.7 * ((t - .7) / .3).clamp(0, 1),
        Paint()..color = AppColors.sky,
      )
      ..drawPath(
        svgPath('M16 9.500l7 12.500H9z'),
        Paint()..color = AppColors.sky.withValues(alpha: .2 * t),
      )
      ..drawPath(
        trimmed(
          svgPath('M16 9.500l7 12.500h-4.200L16 16.800 13.200 22H9z'),
          ((t - .25) / .75).clamp(0, 1),
        ),
        line..color = AppColors.text,
      );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.t != t;
}
