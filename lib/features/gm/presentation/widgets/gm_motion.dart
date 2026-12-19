import 'package:material_ui/material_ui.dart';

/// Shared motion helpers for the GM mobile screens.

/// Page route with a soft fade + rise + slight scale.
Route<T> gmRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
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

/// Replays a short fade/slide whenever [index] changes (keeps tab state alive).
class GmTabTransition extends StatefulWidget {
  const GmTabTransition({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<GmTabTransition> createState() => _GmTabTransitionState();
}

class _GmTabTransitionState extends State<GmTabTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(GmTabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _controller.forward(from: 0);
    }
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
          opacity: 0.35 + 0.65 * _curve.value,
          child: Transform.translate(
            offset: Offset(0, (1 - _curve.value) * 14),
            child: child,
          ),
        );
      },
      child: widget.child,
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
