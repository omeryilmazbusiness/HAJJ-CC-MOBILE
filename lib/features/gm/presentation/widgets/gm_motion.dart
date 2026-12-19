import 'package:material_ui/material_ui.dart';

/// Shared motion helpers for the GM mobile screens.

/// Page route with a soft fade + rise + slight scale.
Route<T> gmRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 520),
    reverseTransitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        reverseCurve: Curves.easeInCubic,
      );
      final under = CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0.55).animate(under),
        child: ScaleTransition(
          scale: Tween<double>(begin: 1, end: 0.97).animate(under),
          child: _gmIncoming(curved, child),
        ),
      );
    },
  );
}

Widget _gmIncoming(Animation<double> curved, Widget child) {
  return Builder(
    builder: (_) {
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.98, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Fades and lifts its child in once, optionally after a staggered delay.
class GmFadeSlideIn extends StatefulWidget {
  const GmFadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 18,
  });

  final Widget child;
  final int index;
  final double offset;

  @override
  State<GmFadeSlideIn> createState() => _GmFadeSlideInState();
}

class _GmFadeSlideInState extends State<GmFadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    final steps = widget.index > 14 ? 14 : widget.index;
    Future<void>.delayed(Duration(milliseconds: steps * 45), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        return Opacity(
          opacity: _curve.value,
          child: Transform.translate(
            offset: Offset(0, (1 - _curve.value) * widget.offset),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Staggers a list of children with [GmFadeSlideIn].
List<Widget> gmStagger(List<Widget> children) {
  return [
    for (var i = 0; i < children.length; i++)
      GmFadeSlideIn(index: i, child: children[i]),
  ];
}

/// Cross-fades between tabs with a soft directional glide, keeping every
/// tab alive (state preserved). The incoming tab drifts in from the side it
/// sits on, the outgoing one eases away in the opposite direction.
class GmTabSwitcher extends StatefulWidget {
  const GmTabSwitcher({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<GmTabSwitcher> createState() => _GmTabSwitcherState();
}

class _GmTabSwitcherState extends State<GmTabSwitcher>
    with SingleTickerProviderStateMixin {
  static const _ease = Cubic(0.22, 1.0, 0.36, 1.0); // easeOutQuint-like

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  int _prev = 0;
  int _dir = 1;

  @override
  void initState() {
    super.initState();
    _prev = widget.index;
  }

  @override
  void didUpdateWidget(GmTabSwitcher old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _prev = old.index;
      _dir = widget.index > old.index ? 1 : -1;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      if (rtl) _dir = -_dir;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _ease.transform(_c.value);
        final animating = _c.value < 1;
        return Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              _slot(i, t, animating),
          ],
        );
      },
    );
  }

  Widget _slot(int i, double t, bool animating) {
    final isCur = i == widget.index;
    final isPrev = animating && i == _prev && !isCur;
    if (!isCur && !isPrev) {
      return Offstage(
        child: TickerMode(enabled: false, child: widget.children[i]),
      );
    }
    double opacity;
    double dx;
    double scale;
    if (isCur) {
      opacity = Curves.easeOut.transform((t * 1.15).clamp(0.0, 1.0));
      dx = (1 - t) * 34 * _dir;
      scale = 0.985 + 0.015 * t;
    } else {
      opacity = (1 - Curves.easeIn.transform((t * 1.6).clamp(0.0, 1.0)));
      dx = -t * 26 * _dir;
      scale = 1 - 0.012 * t;
    }
    return IgnorePointer(
      ignoring: !isCur,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.scale(scale: scale, child: widget.children[i]),
        ),
      ),
    );
  }
}

/// Subtle press-down scale for tappable cards.
class GmPressScale extends StatefulWidget {
  const GmPressScale({super.key, required this.child});

  final Widget child;

  @override
  State<GmPressScale> createState() => _GmPressScaleState();
}

class _GmPressScaleState extends State<GmPressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
