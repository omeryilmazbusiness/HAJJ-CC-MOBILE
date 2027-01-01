import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import 'field_scope.dart';

/// Fills the screen for a moment: the sign draws itself, light bursts out.
/// Goes away by itself or with a tap.
void showDone(
  BuildContext context, {
  required String title,
  String? detail,
  String? number,
  Color color = AppColors.green,
  String icon = 'check',
}) {
  HapticFeedback.mediumImpact();
  Navigator.of(context).push(
    _DoneRoute(
      _Done(
        title: title,
        detail: detail,
        number: number,
        color: color,
        icon: icon,
      ),
    ),
  );
}

/// As [showDone] for something about [id]: says when it still waits on the
/// phone.
void showSent(BuildContext context, String id, String detail) {
  final waits = context.field.waits(id);
  showDone(
    context,
    title: waits
        ? context.l('Saved', 'تم الحفظ')
        : context.l('Sent', 'تم الإرسال'),
    detail: waits
        ? context.l(
            'Goes out by itself once there is a connection.',
            'يُرسل تلقائياً عند عودة الاتصال.',
          )
        : detail,
    color: waits ? AppColors.amber : AppColors.green,
  );
}

/// Opens the phone's own messages to a number.
Future<void> textNumber(BuildContext context, String phone) async {
  try {
    if (await launchUrl(Uri(scheme: 'sms', path: phone.replaceAll(' ', '')))) {
      return;
    }
  } catch (_) {
    // As when nothing can write a message.
  }
  if (context.mounted) context.say(T.same(phone));
}

/// Opens the phone's dialer. The number stays on the screen for a moment, so
/// it can be read where nothing can place a call (a desktop browser).
Future<void> callNumber(BuildContext context, T name, String phone) async {
  showDone(
    context,
    title: context.l('Calling', 'جارٍ الاتصال'),
    detail: context.t(name),
    number: phone,
    icon: 'phone',
  );
  try {
    await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));
  } catch (_) {
    // Nothing here can place a call; the number is on the screen.
  }
}

class _DoneRoute extends PopupRoute<void> {
  _DoneRoute(this.child);

  final Widget child;
  Timer? _timer;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => false;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 420);

  void _close() {
    if (isActive) {
      isCurrent ? navigator?.pop() : navigator?.removeRoute(this);
    }
  }

  @override
  TickerFuture didPush() {
    _timer = Timer(const Duration(milliseconds: 1900), _close);
    return super.didPush();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> a, _) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _close,
        child: child,
      );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> a,
    Animation<double> _,
    Widget child,
  ) => FadeTransition(
    opacity: a,
    child: ScaleTransition(
      scale: Tween(begin: 1.06, end: 1.0).animate(a),
      child: child,
    ),
  );
}

class _Done extends StatelessWidget {
  const _Done({
    required this.title,
    required this.detail,
    required this.number,
    required this.color,
    required this.icon,
  });

  final String title;
  final String? detail;
  final String? number;
  final Color color;
  final String icon;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.background,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -.16),
          radius: .95,
          colors: [color.withValues(alpha: .17), color.withValues(alpha: 0)],
        ),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 210,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (!isCalm(context))
                    Positioned.fill(
                      child: Enter(
                        delay: const Duration(milliseconds: 420),
                        duration: const Duration(milliseconds: 1200),
                        curve: Curves.easeOutCubic,
                        builder: (_, a, _) =>
                            CustomPaint(painter: _Burst(a, color)),
                      ),
                    ),
                  Enter(
                    duration: const Duration(milliseconds: 760),
                    curve: Curves.easeInOutCubic,
                    builder: (_, a, _) => AnimatedBuilder(
                      animation: a,
                      builder: (_, _) => CustomPaint(
                        size: const Size.square(180),
                        painter: _Circle(a.value, color),
                      ),
                    ),
                  ),
                  AppIcon(icon, size: 88, color: color, draw: true),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Reveal(
              order: 3,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: type(28, weight: w600, color: AppColors.bright),
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Reveal(
                order: 5,
                child: Text(
                  detail!,
                  textAlign: TextAlign.center,
                  style: type(17, line: 26, color: AppColors.mutedLight),
                ),
              ),
            ],
            if (number != null) ...[
              const SizedBox(height: 4),
              Reveal(
                order: 6,
                child: Text(
                  number!,
                  textDirection: TextDirection.ltr,
                  style: figure(20, color: AppColors.skyPale),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _Circle extends CustomPainter {
  const _Circle(this.v, this.color);

  final double v;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, [
          color.withValues(alpha: .28 * v),
          color.withValues(alpha: 0),
        ]),
    );
    if (v == 0) return;
    final box = Rect.fromCircle(center: c, radius: r - 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas
      ..drawArc(
        box,
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = color.withValues(alpha: .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawArc(
        box,
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        p..strokeWidth = 2.2,
      );
  }

  @override
  bool shouldRepaint(_Circle old) => old.v != v;
}

/// Sparks and one wave going out from the sign.
class _Burst extends CustomPainter {
  _Burst(this.a, this.color) : super(repaint: a);

  final Animation<double> a;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = a.value;
    if (v == 0 || v == 1) return;
    final c = size.center(Offset.zero), r = size.width * .43;
    canvas.drawCircle(
      c,
      r * (1 + .9 * v),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * (1 - v)
        ..color = color.withValues(alpha: .6 * (1 - v)),
    );
    final rnd = math.Random(7);
    for (var i = 0; i < 34; i++) {
      final angle = i / 34 * math.pi * 2 + rnd.nextDouble() * .2;
      final far = r * (1.04 + (.35 + rnd.nextDouble() * .8) * v);
      canvas.drawCircle(
        c + Offset.fromDirection(angle, far),
        (1 + rnd.nextDouble() * 2.2) * (1 - v),
        Paint()
          ..color = (i.isEven ? color : AppColors.skyLight).withValues(
            alpha: 1 - v,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_Burst old) => false;
}
