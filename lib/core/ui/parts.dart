import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../i18n/app_locale.dart';
import '../i18n/lang.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'motion.dart';

/// Text style in the font of the current language.
TextStyle type(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.text,
  double? line,
  double? spacing,
}) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: line == null ? null : line / size,
  letterSpacing:
      spacing ?? (size >= 24 && !AppTheme.isArabic ? -size * .015 : 0),
  fontFeatures: const [FontFeature.tabularFigures()],
);

/// Large thin figures, always in the Latin font.
TextStyle figure(
  double size, {
  FontWeight weight = FontWeight.w300,
  Color color = AppColors.text,
}) => TextStyle(
  fontFamily: AppFonts.latin,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.12,
  letterSpacing: size > 40 ? -size * .04 : 0,
  fontFeatures: const [FontFeature.tabularFigures()],
);

const w300 = FontWeight.w300;
const w500 = FontWeight.w500;
const w600 = FontWeight.w600;

/// The dark ground with light falling in from above.
class Ground extends StatelessWidget {
  const Ground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    resizeToAvoidBottomInset: true,
    body: CustomPaint(painter: const _GroundPainter(), child: child),
  );
}

class _GroundPainter extends CustomPainter {
  const _GroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rx = size.width * 1.3, ry = 844 * .46;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, -844 * .08)
      ..scale(rx, ry)
      ..drawCircle(
        Offset.zero,
        1,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, 1, [
            AppColors.glow,
            AppColors.glow.withValues(alpha: 0),
          ]),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GroundPainter old) => false;
}

/// An icon in a pool of its own light. [pulse] sends out slow waves.
class Disc extends StatelessWidget {
  const Disc(
    this.icon, {
    super.key,
    required this.color,
    this.size = 50,
    this.iconSize,
    this.pulse = false,
    this.turn = false,
    this.label,
  });

  final String icon;
  final Color color;
  final double size;
  final double? iconSize;
  final bool pulse;
  final bool turn;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          if (pulse && !isCalm(context))
            Loop(
              period: const Duration(milliseconds: 2600),
              builder: (_, a, _) => CustomPaint(painter: _Waves(a, color)),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                stops: const [0, .72],
                colors: [
                  color.withValues(alpha: .3),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          Center(
            child: AppIcon(
              icon,
              size: iconSize ?? size * .54,
              color: color,
              turn: turn,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Waves extends CustomPainter {
  _Waves(this.a, this.color) : super(repaint: a);

  final Animation<double> a;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = Curves.easeOut.transform(a.value);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width * (.26 + .34 * v),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: .55 * (1 - v)),
    );
  }

  @override
  bool shouldRepaint(_Waves old) => old.color != color;
}

/// Progress on a circle, drawn in from the top.
class Ring extends StatelessWidget {
  const Ring({
    super.key,
    required this.value,
    required this.color,
    this.size = 66,
    this.width = 2.5,
    this.child,
  });

  final int value;
  final Color color;
  final double size;
  final double width;
  final Widget? child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value / 100),
    duration: isCalm(context)
        ? Duration.zero
        : const Duration(milliseconds: 1100),
    curve: kEase,
    child: SizedBox.square(
      dimension: size,
      child: Center(child: child),
    ),
    builder: (_, v, child) =>
        CustomPaint(painter: _RingPainter(v, color, width), child: child),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.v, this.color, this.width);

  final double v;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2 - width;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, p..color = AppColors.track);
    if (v <= 0) return;
    final box = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawArc(
        box,
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 2.4
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.8)
          ..color = color.withValues(alpha: .38),
      )
      ..drawArc(box, -math.pi / 2, math.pi * 2 * v, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.color != color;
}

/// A hairline that fills, with a point of light at its end.
class Bar extends StatelessWidget {
  const Bar({super.key, required this.value, required this.color});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value / 100),
    duration: isCalm(context)
        ? Duration.zero
        : const Duration(milliseconds: 1100),
    curve: kEase,
    builder: (context, v, _) => CustomPaint(
      size: const Size(double.infinity, 6),
      painter: _BarPainter(v, color, Directionality.of(context)),
    ),
  );
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.v, this.color, this.dir);

  final double v;
  final Color color;
  final TextDirection dir;

  @override
  void paint(Canvas canvas, Size size) {
    if (dir == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final y = size.height / 2, end = size.width * v;
    final p = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      p..color = AppColors.track,
    );
    if (v <= 0) return;
    canvas
      ..drawLine(Offset(0, y), Offset(end, y), p..color = color)
      ..drawCircle(
        Offset(end, y),
        4,
        Paint()
          ..color = color.withValues(alpha: .7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.v != v || old.color != color || old.dir != dir;
}

/// A figure over a word; the figures also choose what the list shows.
typedef Fig = ({String id, String label, int value, Color color});

/// The row of figures. One line of light slides to the chosen one.
class Figs extends StatelessWidget {
  const Figs({
    super.key,
    required this.items,
    required this.selected,
    required this.onPick,
  });

  final List<Fig> items;
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final at = math.max(0, items.indexWhere((f) => f.id == selected));
    final color = items[at].color;
    return SizedBox(
      height: 72,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: isCalm(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 460),
              curve: kEase,
              alignment: AlignmentDirectional(
                items.length == 1 ? 0 : at / (items.length - 1) * 2 - 1,
                1,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / items.length,
                heightFactor: 1,
                child: _LightLine(color: color, up: true),
              ),
            ),
          ),
          Row(
            children: [
              for (final f in items)
                Expanded(
                  child: Tap(
                    key: Key('fig_${f.id}'),
                    label: '${f.value} ${f.label}',
                    selected: f.id == selected,
                    light: f.color,
                    lightRadius: 70,
                    onTap: () => onPick(f.id),
                    child: ExcludeSemantics(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CountUp(
                            f.value,
                            style: figure(
                              28,
                              color: f.id == selected
                                  ? f.color
                                  : AppColors.mutedLight,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            f.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.fade,
                            style: type(
                              13,
                              line: 18,
                              color: f.id == selected
                                  ? AppColors.text
                                  : AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 7),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A short line with light spilling from it, up (figures) or down (bar).
class _LightLine extends StatelessWidget {
  const _LightLine({required this.color, required this.up});

  final Color color;
  final bool up;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Color?>(
    tween: ColorTween(end: color),
    duration: const Duration(milliseconds: 300),
    builder: (_, c, _) =>
        CustomPaint(painter: _LightLinePainter(c ?? color, up)),
  );
}

class _LightLinePainter extends CustomPainter {
  const _LightLinePainter(this.color, this.up);

  final Color color;
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final y = up ? size.height - 1 : 1.0, w = size.width;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(w / 2, y)
      ..scale(w * .5, size.height * .8)
      ..drawCircle(
        Offset.zero,
        1,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, 1, [
            color.withValues(alpha: .26),
            color.withValues(alpha: 0),
          ]),
      )
      ..restore();
    final half = math.min(w * .34, 22.0) + (up ? 6 : 0);
    canvas.drawLine(
      Offset(w / 2 - half, y),
      Offset(w / 2 + half, y),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_LightLinePainter old) => old.color != color;
}

/// The light over the chosen tab.
class TabLight extends StatelessWidget {
  const TabLight({super.key});

  @override
  Widget build(BuildContext context) =>
      const _LightLine(color: AppColors.sky, up: false);
}

/// A heading on a line of light that draws itself.
class Heading extends StatelessWidget {
  const Heading(
    this.text, {
    super.key,
    required this.color,
    this.count,
    this.open,
    this.onTap,
    this.top = 22,
  });

  final String text;
  final Color color;
  final String? count;

  /// Set for a group that folds.
  final bool? open;
  final VoidCallback? onTap;
  final double top;

  @override
  Widget build(BuildContext context) {
    final row = Enter(
      duration: const Duration(milliseconds: 1000),
      builder: (_, a, child) => AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) => CustomPaint(
          painter: _UnderPainter(color, a.value, Directionality.of(context)),
          child: child,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 3, bottom: 9),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type(17, weight: w600, line: 24),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      count!,
                      textDirection: TextDirection.ltr,
                      style: figure(
                        14,
                        weight: FontWeight.w400,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (open != null)
              AnimatedRotation(
                turns: open! ? 0 : (context.isArabic ? .25 : -.25),
                duration: const Duration(milliseconds: 320),
                curve: kEase,
                child: const AppIcon('down', size: 18, color: AppColors.muted),
              ),
          ],
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: onTap == null
          ? Semantics(header: true, child: row)
          : Tap(onTap: onTap, light: color, scale: .99, child: row),
    );
  }
}

class _UnderPainter extends CustomPainter {
  const _UnderPainter(this.color, this.v, this.dir);

  final Color color;
  final double v;
  final TextDirection dir;

  @override
  void paint(Canvas canvas, Size size) {
    if (dir == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final w = size.width * .72 * v;
    if (w <= 0) return;
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 1, w, 1),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w, 0), [
          color,
          color.withValues(alpha: 0),
        ]),
    );
  }

  @override
  bool shouldRepaint(_UnderPainter old) =>
      old.v != v || old.color != color || old.dir != dir;
}

enum BtnKind { sky, green, purple, soft }

/// The big pill. A streak of light crosses the main one now and then.
class Btn extends StatelessWidget {
  const Btn({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.kind = BtnKind.sky,
    this.turnIcon = false,
    this.busy = false,
    this.softColor = AppColors.purpleSoft,
  });

  final String label;
  final String? icon;
  final BtnKind kind;
  final bool turnIcon;
  final bool busy;
  final Color softColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final soft = kind == BtnKind.soft;
    final on = onTap != null || busy;
    final base = switch (kind) {
      BtnKind.sky => AppColors.sky,
      BtnKind.green => AppColors.green,
      BtnKind.purple => AppColors.purple,
      BtnKind.soft => softColor.withValues(alpha: .15),
    };
    final fill = on ? base : const Color(0x217DBEF0);
    final ink = !on
        ? AppColors.mutedLight
        : soft
        ? softColor
        : AppColors.onAccent;
    return Tap(
      onTap: busy ? null : onTap,
      label: label,
      light: soft ? softColor : Colors.white,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        height: 60,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            if (on && !soft)
              BoxShadow(
                color: base.withValues(alpha: .28),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (on && !soft && !isCalm(context))
              Loop(
                period: const Duration(milliseconds: 4200),
                builder: (_, a, _) => CustomPaint(painter: _Streak(a)),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ExcludeSemantics(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: busy
                      ? Center(
                          key: const ValueKey('busy'),
                          child: Orbit(size: 30, color: ink),
                        )
                      : FittedBox(
                          key: ValueKey('$label$on'),
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null) ...[
                                AppIcon(
                                  icon!,
                                  size: 23,
                                  color: ink,
                                  turn: turnIcon,
                                ),
                                const SizedBox(width: 10),
                              ],
                              Text(
                                label,
                                style: type(17, weight: w600, color: ink),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Streak extends CustomPainter {
  _Streak(this.a) : super(repaint: a);

  final Animation<double> a;

  @override
  void paint(Canvas canvas, Size size) {
    // Crosses in the first third, then rests.
    final v = a.value / .32;
    if (v >= 1) return;
    final x = (size.width + 160) * Curves.easeInOut.transform(v) - 80;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x - 60, 0),
          Offset(x + 60, 26),
          [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: .34),
            Colors.white.withValues(alpha: 0),
          ],
          const [0, .5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_Streak old) => false;
}

/// The waiting sign: a comet on a circle.
class Orbit extends StatelessWidget {
  const Orbit({super.key, this.size = 44, this.color = AppColors.sky});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Spin(
    period: const Duration(milliseconds: 1100),
    child: CustomPaint(size: Size.square(size), painter: _Comet(color)),
  );
}

class _Comet extends CustomPainter {
  const _Comet(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2 - 2;
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..shader = ui.Gradient.sweep(
            c,
            [color.withValues(alpha: 0), color],
            const [.15, 1],
          ),
      )
      ..drawCircle(Offset(c.dx + r, c.dy), 2.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Comet old) => old.color != color;
}

/// An icon that can be pressed, 44 points wide.
class IconBtn extends StatelessWidget {
  const IconBtn(
    this.icon, {
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.soft,
    this.size = 24,
    this.turn = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double size;
  final bool turn;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    label: label,
    scale: .84,
    light: color,
    lightRadius: 44,
    child: SizedBox.square(
      dimension: 44,
      child: Center(
        child: AppIcon(icon, size: size, color: color, turn: turn),
      ),
    ),
  );
}

/// The green round phone.
class CallBtn extends StatelessWidget {
  const CallBtn({
    super.key,
    required this.label,
    required this.onTap,
    this.size = 48,
    this.icon = 'phone',
    this.color = AppColors.green,
  });

  final String label;
  final VoidCallback onTap;
  final double size;
  final String icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    label: label,
    scale: .88,
    light: color,
    lightRadius: 50,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: .26), color.withValues(alpha: .07)],
        ),
      ),
      child: AppIcon(icon, size: size * .47, color: color),
    ),
  );
}

/// A frameless field on one line that lights up from the middle.
class LineField extends StatefulWidget {
  const LineField({
    super.key,
    required this.controller,
    required this.hint,
    this.icon,
    this.lines = 1,
    this.obscure = false,
    this.enabled = true,
    this.autofocus = false,
    this.autofill,
    this.keyboard,
    this.action,
    this.onChanged,
    this.onSubmitted,
    this.focus,
    this.trailing,
    this.fieldKey,
    this.top = 14,
  });

  final TextEditingController controller;
  final String hint;
  final String? icon;
  final int lines;
  final bool obscure;
  final bool enabled;
  final bool autofocus;
  final List<String>? autofill;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focus;
  final Widget? trailing;
  final Key? fieldKey;
  final double top;

  @override
  State<LineField> createState() => _LineFieldState();
}

class _LineFieldState extends State<LineField> {
  late final FocusNode _own = FocusNode();
  FocusNode get _focus => widget.focus ?? _own;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: widget.top),
    child: Stack(
      children: [
        Row(
          crossAxisAlignment: widget.lines > 1
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              AppIcon(widget.icon!, size: 22, color: AppColors.skyLight),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Semantics(
                label: widget.hint,
                child: TextField(
                  key: widget.fieldKey,
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  obscureText: widget.obscure,
                  minLines: widget.lines,
                  maxLines: widget.lines,
                  autofillHints: widget.autofill,
                  keyboardType: widget.keyboard,
                  textInputAction: widget.action,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  cursorWidth: 1.6,
                  style: type(17),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    hintText: widget.hint,
                    hintMaxLines: 1,
                    hintStyle: type(17, color: AppColors.muted),
                  ),
                ),
              ),
            ),
            ?widget.trailing,
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(height: 1, color: AppColors.line),
              TweenAnimationBuilder<double>(
                tween: Tween(end: _focus.hasFocus ? 1 : 0),
                duration: const Duration(milliseconds: 420),
                curve: kEase,
                builder: (_, v, _) => FractionallySizedBox(
                  widthFactor: v,
                  child: Container(
                    height: 1.6,
                    decoration: const BoxDecoration(
                      color: AppColors.sky,
                      boxShadow: [
                        BoxShadow(color: AppColors.sky, blurRadius: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// An on/off switch.
class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 320),
    curve: kEase,
    width: 48,
    height: 28,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: on ? AppColors.sky : const Color(0x3D94A3B8),
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        if (on)
          BoxShadow(
            color: AppColors.sky.withValues(alpha: .35),
            blurRadius: 14,
          ),
      ],
    ),
    child: AnimatedAlign(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      alignment: on
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? AppColors.onAccent : AppColors.soft,
        ),
      ),
    ),
  );
}

/// EN | عربي
class LangPick extends StatelessWidget {
  const LangPick({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = LangScope.of(context);
    Widget one(AppLocale l, String text, Key key) {
      final on = lang.locale == l;
      return Tap(
        key: key,
        selected: on,
        label: text,
        lightRadius: 50,
        onTap: () => lang.setLocale(l),
        child: ExcludeSemantics(
          child: SizedBox(
            width: 58,
            height: 44,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  text,
                  style:
                      type(
                        15,
                        weight: on ? w600 : FontWeight.w400,
                        color: on ? AppColors.bright : AppColors.muted,
                        line: 22,
                      ).copyWith(
                        fontFamily: l == AppLocale.ar
                            ? AppFonts.arabic
                            : AppFonts.latin,
                      ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: kEase,
                  width: on ? 30 : 0,
                  height: 2,
                  decoration: BoxDecoration(
                    color: AppColors.sky,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        one(AppLocale.en, 'EN', const Key('lang_en_button')),
        one(AppLocale.ar, 'عربي', const Key('lang_ar_button')),
      ],
    );
  }
}

/// Short lines around a circle, like a watch.
class Ticks extends StatelessWidget {
  const Ticks({
    super.key,
    required this.size,
    this.minor = 4,
    this.major = 9,
    this.rings = const [],
  });

  final double size;
  final double minor;
  final double major;
  final List<double> rings;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _TicksPainter(minor, major, rings),
  );
}

class _TicksPainter extends CustomPainter {
  const _TicksPainter(this.minor, this.major, this.rings);

  final double minor;
  final double major;
  final List<double> rings;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1;
    for (var a = 0; a < 360; a += 3) {
      final big = a % 30 == 0;
      final d = Offset.fromDirection(a * math.pi / 180);
      canvas.drawLine(
        c + d * r,
        c + d * (r - (big ? major : minor)),
        p
          ..color = big
              ? AppColors.skyLight.withValues(alpha: .75)
              : AppColors.sky.withValues(alpha: .3),
      );
    }
    for (final (i, ring) in rings.indexed) {
      canvas.drawCircle(
        c,
        ring,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.sky.withValues(alpha: i == 0 ? .18 : .12),
      );
    }
  }

  @override
  bool shouldRepaint(_TicksPainter old) => false;
}

/// The beam of a radar.
class Beam extends StatelessWidget {
  const Beam({
    super.key,
    required this.size,
    this.strength = .2,
    this.from = .7,
  });

  final double size;
  final double strength;
  final double from;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: SweepGradient(
        stops: [from, 1],
        colors: [
          AppColors.sky.withValues(alpha: 0),
          AppColors.sky.withValues(alpha: strength),
        ],
      ),
    ),
    child: SizedBox.square(dimension: size),
  );
}

/// The radar with the mark in it: sign-in and every wait.
class Radar extends StatelessWidget {
  const Radar({super.key, this.size = 226, this.fast = false});

  final double size;

  /// The beam hurries while the app is waiting for an answer.
  final bool fast;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * .62,
            height: size * .62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.sky.withValues(alpha: .32),
                  AppColors.sky.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          Spin(
            period: Duration(milliseconds: fast ? 1100 : 5000),
            child: Beam(size: size - 6, strength: .34),
          ),
          Spin(
            period: const Duration(seconds: 80),
            child: Ticks(
              size: size,
              minor: 5,
              major: 12,
              rings: [size / 2 - .5, size * .345],
            ),
          ),
          BrandMark(size: size * .425, draw: true),
        ],
      ),
    ),
  );
}
