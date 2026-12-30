import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../../auth/presentation/widgets/auth_scroll.dart' show Wordmark;
import '../models/field_models.dart';
import '../widgets/field_scope.dart';
import '../widgets/rows.dart';
import 'field_shell.dart';
import 'sheets.dart';
import 'team_pages.dart';

/// The state of my place in one look, and what needs me now.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Program? _pick;

  Future<void> _openRegion(Place region) async {
    final boss = await context.openFieldSheet<Person>(
      AppColors.score(region.score),
      RegionSheet(region: region),
    );
    if (boss != null && mounted) {
      await context.openField<void>(PersonPage(person: boss));
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = context.field, l = context.l;
    final news = field.unread;
    final urgent = field
        .issues()
        .where((i) => i.severity == Severity.critical && i.isActive)
        .take(2);
    final late =
        field
            .tasks()
            .where((t) => t.late && t.status == TaskStatus.open)
            .toList()
          ..sort((a, b) {
            int mine(FieldTask t) => t.assignee == field.me.id ? 0 : 1;
            return mine(a) - mine(b);
          });
    final now = [
      for (final i in urgent) IssueRow(i),
      if (late.isNotEmpty) TaskRow(late.first),
    ];

    return TabScroll(
      children: [
        TabTop(
          leading: Row(
            children: [
              const BrandMark(size: 30, draw: true),
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: const Wordmark(size: 17),
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 420),
          curve: kEase,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            child: news == null
                ? const SizedBox(width: double.infinity)
                : _NewsLine(news, key: ValueKey(news.id)),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Dial(
            score: field.score,
            pick: _pick,
            label: field.me.place,
            trend: _pick == null ? null : field.trend(_pick!),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (i, p) in Program.values.indexed)
              Expanded(
                child: Reveal(
                  order: 3 + i * 2,
                  child: _ProgramFigure(
                    program: p,
                    value: field.score.programs[p]!,
                    selected: _pick == p,
                    dim: _pick != null && _pick != p,
                    onTap: () => setState(() => _pick = _pick == p ? null : p),
                  ),
                ),
              ),
          ],
        ),
        Heading(
          l('Now', 'الآن'),
          color: AppColors.red,
          count: '${now.length}',
          top: 12,
        ),
        for (final (i, w) in now.indexed) Reveal(order: 5 + i, child: w),
        Heading(
          switch (field.role) {
            Role.gm => l('Regions', 'المناطق'),
            Role.sup => l('Camps', 'المخيمات'),
            _ when field.isLive => l('Tents', 'الخيام'),
            _ => l('Blocks', 'المجمعات'),
          },
          color: AppColors.sky,
          count: '${field.places.length}',
        ),
        const SizedBox(height: 14),
        _PlaceRings(
          places: field.places,
          short:
              field.role == Role.sup || field.isLive && field.role != Role.gm,
          onTap: field.role == Role.gm ? _openRegion : null,
        ),
      ],
    );
  }
}

class _NewsLine extends StatelessWidget {
  const _NewsLine(this.news, {super.key});

  final News news;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0x00A78BFA), Color(0x14A78BFA), Color(0x00A78BFA)],
      ),
    ),
    child: SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: Tap(
              key: const Key('news_line'),
              light: AppColors.purple,
              onTap: () => openNews(context),
              child: Row(
                children: [
                  const AppIcon('news', color: AppColors.purple, draw: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.t(news.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type(15, weight: w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconBtn(
            'check',
            key: const Key('news_line_ok'),
            label: context.l('Got it', 'قرأت وفهمت'),
            color: AppColors.green,
            onTap: () => context.attempt(() => context.field.markRead(news.id)),
          ),
        ],
      ),
    ),
  );
}

/// Three programmes on three circles under a turning beam.
class Dial extends StatelessWidget {
  const Dial({
    super.key,
    required this.score,
    required this.label,
    this.pick,
    this.trend,
  });

  final Score score;
  final T label;
  final Program? pick;

  /// How the picked programme stood lately.
  final List<int>? trend;

  static const double size = 250;

  @override
  Widget build(BuildContext context) {
    final p = pick;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Spin(
            period: Duration(seconds: 7),
            child: Beam(size: size - 12, strength: .18, from: .74),
          ),
          const Spin(
            period: Duration(seconds: 90),
            child: Ticks(size: size),
          ),
          for (final (i, g) in Program.values.indexed)
            _Arc(
              program: g,
              value: score.programs[g]!,
              radius: (112 - i * 13) * size / 266,
              state: p == null
                  ? 0
                  : p == g
                  ? 1
                  : -1,
              order: i,
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CountUp(
                    p == null ? score.total : score.programs[p]!,
                    style: figure(
                      64,
                      weight: FontWeight.w200,
                      color: AppColors.bright,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12, left: 4),
                    child: Text(
                      '%',
                      style: figure(22, color: const Color(0xFF9DB0C6)),
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 30,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 360),
                  child: p == null
                      ? Text(
                          context.t(label),
                          key: const ValueKey('scope'),
                          style: type(14, color: AppColors.muted),
                        )
                      : Enter(
                          key: ValueKey(p),
                          duration: const Duration(milliseconds: 1000),
                          curve: Curves.easeInOutCubic,
                          builder: (_, a, _) => CustomPaint(
                            size: const Size(92, 26),
                            painter: _Trend(a, trend!, p.color),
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

class _Arc extends StatelessWidget {
  const _Arc({
    required this.program,
    required this.value,
    required this.radius,
    required this.state,
    required this.order,
  });

  final Program program;
  final int value;
  final double radius;

  /// 1 chosen, -1 another one is, 0 none is.
  final int state;
  final int order;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    duration: const Duration(milliseconds: 360),
    opacity: state < 0 ? .22 : 1,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: state > 0 ? 6 : 4),
      duration: const Duration(milliseconds: 420),
      curve: kEase,
      builder: (_, width, _) => Enter(
        delay: Duration(milliseconds: 140 * order),
        duration: const Duration(milliseconds: 1500),
        builder: (_, a, _) => AnimatedBuilder(
          animation: a,
          builder: (_, _) => CustomPaint(
            size: const Size.square(Dial.size),
            painter: _ArcPainter(
              value / 100 * a.value,
              program.color,
              radius,
              width,
            ),
          ),
        ),
      ),
    ),
  );
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter(this.v, this.color, this.radius, this.width);

  final double v;
  final Color color;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0x2194A3B8),
    );
    if (v <= 0) return;
    final box = Rect.fromCircle(center: c, radius: radius);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color;
    canvas
      ..drawArc(
        box,
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 1.8
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
          ..color = color.withValues(alpha: .34),
      )
      ..drawArc(box, -math.pi / 2, math.pi * 2 * v, false, p);
    // A point of light leads the line.
    final tip =
        c + Offset.fromDirection(-math.pi / 2 + math.pi * 2 * v, radius);
    canvas
      ..drawCircle(
        tip,
        width * 1.6,
        Paint()
          ..color = Colors.white.withValues(alpha: .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawCircle(tip, width * .42, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.v != v || old.width != width;
}

class _Trend extends CustomPainter {
  _Trend(this.a, this.values, this.color) : super(repaint: a);

  final Animation<double> a;
  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(math.min) - 4, high = values.reduce(math.max) + 2;
    final path = Path();
    for (final (i, v) in values.indexed) {
      final x = 2 + i * (size.width - 4) / (values.length - 1);
      final y = size.height - 2 - (v - low) / (high - low) * (size.height - 4);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      trimmed(path, a.value),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_Trend old) => old.color != color;
}

class _ProgramFigure extends StatelessWidget {
  const _ProgramFigure({
    required this.program,
    required this.value,
    required this.selected,
    required this.dim,
    required this.onTap,
  });

  final Program program;
  final int value;
  final bool selected;
  final bool dim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
    key: Key('program_${program.name}'),
    label: '$value ${context.t(program.label)}',
    selected: selected,
    light: program.color,
    lightRadius: 80,
    onTap: onTap,
    child: ExcludeSemantics(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 280),
        opacity: dim ? .45 : 1,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 10),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(program.icon, size: 21, color: program.color),
                  const SizedBox(width: 7),
                  CountUp(value, style: figure(25)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                context.t(program.label),
                style: type(13, line: 18, color: AppColors.mutedLight),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PlaceRings extends StatelessWidget {
  const _PlaceRings({
    required this.places,
    required this.short,
    required this.onTap,
  });

  final List<Place> places;

  /// Camps go by their number alone.
  final bool short;
  final ValueChanged<Place>? onTap;

  @override
  Widget build(BuildContext context) {
    Widget one(int i, Place p) {
      final item = SizedBox(
        width: 84,
        child: Column(
          children: [
            Ring(
              value: p.score,
              color: AppColors.score(p.score),
              child: Text(
                '${p.score}%',
                textDirection: TextDirection.ltr,
                style: figure(18),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              short ? p.short : context.t(p.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type(13, line: 18, color: AppColors.soft),
            ),
          ],
        ),
      );
      return Reveal(
        order: 6 + i,
        child: onTap == null
            ? item
            : Tap(
                key: Key('region_${p.id}'),
                onTap: () => onTap!(p),
                scale: .92,
                lightRadius: 70,
                child: item,
              ),
      );
    }

    if (places.length <= 4) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final (i, p) in places.indexed) Flexible(child: one(i, p)),
        ],
      );
    }
    // Runs to the edges of the screen.
    return SizedBox(
      height: 100,
      child: OverflowBox(
        maxWidth: MediaQuery.sizeOf(context).width,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: places.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) => one(i, places[i]),
        ),
      ),
    );
  }
}
