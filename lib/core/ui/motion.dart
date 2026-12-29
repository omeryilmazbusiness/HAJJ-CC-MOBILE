import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The one curve of the app: quick start, long soft landing.
const Curve kEase = Cubic(.22, 1, .36, 1);

/// Whether the person asked their device for less motion.
bool isCalm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Runs [builder] with a value that keeps going from 0 to 1. Stands still at
/// [still] when the device asks for less motion.
class Loop extends StatefulWidget {
  const Loop({
    super.key,
    required this.period,
    required this.builder,
    this.child,
    this.still = 0,
  });

  final Duration period;
  final double still;
  final Widget? child;
  final Widget Function(BuildContext, Animation<double>, Widget?) builder;

  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(Loop old) {
    super.didUpdateWidget(old);
    if (old.period != widget.period) {
      _c
        ..stop()
        ..duration = widget.period;
      _run();
    }
  }

  void _run() {
    if (isCalm(context)) {
      _c
        ..stop()
        ..value = widget.still;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: widget.builder(context, _c, widget.child));
}

/// Turns [child] around once per [period].
class Spin extends StatelessWidget {
  const Spin({super.key, required this.period, required this.child});

  final Duration period;
  final Widget child;

  @override
  Widget build(BuildContext context) => Loop(
    period: period,
    child: RepaintBoundary(child: child),
    builder: (_, a, child) => RotationTransition(turns: a, child: child),
  );
}

/// Plays once when it appears, from 0 to 1, after [delay].
class Enter extends StatefulWidget {
  const Enter({
    super.key,
    required this.builder,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 700),
    this.curve = kEase,
    this.child,
  });

  final Duration delay;
  final Duration duration;
  final Curve curve;
  final Widget? child;
  final Widget Function(BuildContext, Animation<double>, Widget?) builder;

  @override
  State<Enter> createState() => _EnterState();
}

class _EnterState extends State<Enter> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.delay.inMicroseconds /
          math.max(1, (widget.delay + widget.duration).inMicroseconds),
      1,
      curve: widget.curve,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    isCalm(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _a, widget.child);
}

/// Lets [child] rise into place; [order] staggers neighbours.
class Reveal extends StatelessWidget {
  const Reveal({super.key, this.order = 0, this.dy = 22, required this.child});

  final int order;
  final double dy;
  final Widget child;

  @override
  Widget build(BuildContext context) => Enter(
    delay: Duration(milliseconds: 48 * math.min(order, 12)),
    child: child,
    builder: (_, a, child) => AnimatedBuilder(
      animation: a,
      child: child,
      builder: (_, child) {
        if (a.value == 1) return child!;
        return Opacity(
          opacity: a.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy * (1 - a.value)),
            child: Transform.scale(scale: .96 + .04 * a.value, child: child),
          ),
        );
      },
    ),
  );
}

/// A number that counts to its value.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: isCalm(context)
        ? Duration.zero
        : const Duration(milliseconds: 1100),
    curve: kEase,
    builder: (_, v, _) => Text(
      '${v.round()}',
      semanticsLabel: '$value',
      style: style,
      textDirection: TextDirection.ltr,
    ),
  );
}

/// Anything that can be pressed: it gives way a little, a soft light follows
/// the finger, and the phone ticks.
class Tap extends StatefulWidget {
  const Tap({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
    this.toggled,
    this.checked,
    this.light = AppColors.sky,
    this.scale = .97,
    this.lightRadius = 130,
    this.behavior = HitTestBehavior.opaque,
  });

  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? selected;
  final bool? toggled;
  final bool? checked;
  final Color light;
  final double scale;
  final double lightRadius;
  final HitTestBehavior behavior;

  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
    reverseDuration: const Duration(milliseconds: 420),
  );
  Offset _at = Offset.zero;
  bool _focus = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap() {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: widget.toggled == null && widget.checked == null,
      enabled: on,
      label: widget.label,
      selected: widget.selected,
      toggled: widget.toggled,
      checked: widget.checked,
      child: FocusableActionDetector(
        enabled: on,
        mouseCursor: on ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _tap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: widget.behavior,
          onTapDown: on
              ? (d) {
                  _at = d.localPosition;
                  if (!isCalm(context)) _c.forward();
                }
              : null,
          onTapUp: on ? (_) => _c.reverse() : null,
          onTapCancel: on ? _c.reverse : null,
          onTap: on ? _tap : null,
          child: AnimatedBuilder(
            animation: _c,
            child: widget.child,
            builder: (_, child) => Transform.scale(
              scale: 1 - (1 - widget.scale) * kEase.transform(_c.value),
              child: CustomPaint(
                foregroundPainter: _c.value > 0 || _focus
                    ? _TouchLight(
                        _at,
                        widget.light,
                        _c.value,
                        _focus,
                        widget.lightRadius,
                      )
                    : null,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TouchLight extends CustomPainter {
  const _TouchLight(this.at, this.color, this.v, this.focus, this.radius);

  final Offset at;
  final Color color;
  final double v;
  final bool focus;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (v > 0) {
      final r = radius * (.5 + .5 * v);
      canvas.drawCircle(
        at,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(at, r, [
            color.withValues(alpha: .2 * v),
            color.withValues(alpha: 0),
          ]),
      );
    }
    if (focus) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).inflate(3),
          const Radius.circular(14),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.skyLight,
      );
    }
  }

  @override
  bool shouldRepaint(_TouchLight old) =>
      old.v != v || old.at != at || old.focus != focus;
}

/// Pages come forward out of depth while the one below steps back into it.
class DepthTransitionsBuilder extends PageTransitionsBuilder {
  const DepthTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 560);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 400);

  @override
  Widget buildTransitions<R>(
    PageRoute<R> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (isCalm(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final side = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: _EdgeBack(route: route, child: child),
      builder: (context, child) {
        final back = animation.status == AnimationStatus.reverse;
        final a = (back ? Curves.easeInCubic : kEase).transform(
          animation.value.clamp(0.0, 1.0),
        );
        final s = kEase.transform(secondaryAnimation.value.clamp(0.0, 1.0));
        final width = MediaQuery.sizeOf(context).width;
        // One fixed tree, so the page keeps its state while it moves.
        return Transform.translate(
          offset: Offset(side * width * (.22 * (1 - a) - .1 * s), 0),
          child: Transform.scale(
            scale: 1 - .05 * (1 - a) - .07 * s,
            child: Opacity(
              opacity: (animation.value * 2.4).clamp(0.0, 1.0),
              child: ClipRRect(
                clipBehavior: a < 1 || s > 0 ? Clip.antiAlias : Clip.none,
                borderRadius: BorderRadius.circular(30 * (1 - a + s)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child!,
                    if (s > 0)
                      IgnorePointer(
                        child: ColoredBox(
                          color: Colors.black.withValues(alpha: .6 * s),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Swipe from the edge to go back, on phones without a system gesture for it.
class _EdgeBack extends StatefulWidget {
  const _EdgeBack({required this.route, required this.child});

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_EdgeBack> createState() => _EdgeBackState();
}

class _EdgeBackState extends State<_EdgeBack> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    final on =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        !widget.route.isFirst;
    final side = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (on)
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 22,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: (_) => _dx = 0,
              onHorizontalDragUpdate: (d) => _dx += d.delta.dx * side,
              onHorizontalDragEnd: (d) {
                if (_dx > 60 || (d.primaryVelocity ?? 0) * side > 500) {
                  Navigator.of(context).maybePop();
                }
              },
            ),
          ),
      ],
    );
  }
}

/// Opens [page] on top of the current one.
Future<R?> openPage<R>(BuildContext context, Widget page) =>
    Navigator.of(context).push<R>(MaterialPageRoute(builder: (_) => page));

/// Slides a panel of light up over the blurred screen. Drag it down, tap
/// beside it, or go back to close it.
Future<R?> openSheet<R>(
  BuildContext context, {
  required Color color,
  required WidgetBuilder builder,
}) => Navigator.of(context).push<R>(_SheetRoute(color, builder));

class _SheetRoute<R> extends PopupRoute<R> {
  _SheetRoute(this.color, this.builder);

  final Color color;
  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 520);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildPage(BuildContext context, Animation<double> a, _) => _Sheet(
    animation: a,
    color: color,
    child: Builder(builder: builder),
  );
}

class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.animation,
    required this.color,
    required this.child,
  });

  final Animation<double> animation;
  final Color color;
  final Widget child;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  double _drag = 0;
  bool _held = false;

  void _end(DragEndDetails d) {
    if (_drag > 110 || (d.primaryVelocity ?? 0) > 700) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _held = false;
        _drag = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final panel = Material(
      type: MaterialType.transparency,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: media.size.height * .88),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.sheet,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          gradient: RadialGradient(
            center: const Alignment(0, -1.15),
            radius: 1.1,
            colors: [
              Color.alphaBlend(
                widget.color.withValues(alpha: .2),
                AppColors.sheet,
              ),
              AppColors.sheet,
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  22,
                  28,
                  22,
                  28 + media.padding.bottom,
                ),
                child: widget.child,
              ),
              // The handle, and the strip that can be dragged.
              Positioned(
                left: 0,
                right: 70,
                top: 0,
                height: 64,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragStart: (_) => setState(() => _held = true),
                  onVerticalDragUpdate: (d) =>
                      setState(() => _drag = math.max(0, _drag + d.delta.dy)),
                  onVerticalDragEnd: _end,
                ),
              ),
              Positioned(
                top: 10,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: widget.animation,
      child: panel,
      builder: (context, child) {
        final back = widget.animation.status == AnimationStatus.reverse;
        final v = (back ? Curves.easeInCubic : kEase).transform(
          widget.animation.value,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 9 * v, sigmaY: 9 * v),
                child: ColoredBox(
                  color: const Color(0xFF05080E).withValues(alpha: .66 * v),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionalTranslation(
                translation: Offset(0, 1 - v),
                child: AnimatedContainer(
                  duration: _held
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
                  curve: kEase,
                  transform: Matrix4.translationValues(0, _drag, 0),
                  child: child,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
