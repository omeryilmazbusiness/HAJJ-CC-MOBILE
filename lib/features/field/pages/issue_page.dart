import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../state/field_controller.dart';
import '../widgets/done.dart';
import '../widgets/field_scope.dart';
import '../widgets/media.dart';
import '../widgets/rows.dart';
import 'capture_page.dart';
import 'sheets.dart';

/// One issue: the photo, where, how much time is left, who can help, and the
/// two things that can be done about it.
class IssuePage extends StatefulWidget {
  const IssuePage({super.key, required this.id});

  final String id;

  @override
  State<IssuePage> createState() => _IssuePageState();
}

class _IssuePageState extends State<IssuePage> {
  final _scroll = ScrollController();
  bool _busy = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// One step at a time; the button shows that it runs.
  Future<bool> _step(Future<bool> Function() step) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      return await context.attempt(step) ?? false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fixed(FieldController field, Issue i) async {
    final sent = await context.openField<CaptureResult>(
      CapturePage(
        title: context.t(i.title),
        place: context.t(i.spot),
        sendLabel: context.l('Send for approval', 'إرسال للاعتماد'),
        send: (r) => field.sendFix(i.id, r.shots, r.note),
      ),
    );
    if (sent == null || !mounted) return;
    showDone(
      context,
      title: context.l('Sent', 'تم الإرسال'),
      detail: context.l('Waiting for the GPM.', 'بانتظار GPM.'),
    );
  }

  Future<void> _blocked(FieldController field, Issue i) async {
    final reason = await context.openFieldSheet<T>(
      AppColors.purple,
      const ReasonSheet(),
    );
    if (reason == null || !mounted) return;
    if (await _step(() => field.block(i.id, reason)) && mounted) {
      final who = roleLabel(field.issue(i.id)?.holder);
      showDone(
        context,
        color: AppColors.purple,
        title: context.l('Sent', 'تم الإرسال'),
        detail: context.l('${who.en} has it.', 'لدى ${who.ar}.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = context.field;
    final i = field.issue(widget.id);
    if (i == null) return const Ground(child: SizedBox());
    final l = context.l;
    final act = field.canAct(i), up = field.canSendUp(i);
    final state = issueState(context, i, field);
    final solved = i.status == IssueStatus.solved;
    final firm = field.firmOf(i), reporter = field.person(i.reporter);
    final media = [...i.shots, ...i.fix];
    final detail = context.t(i.detail);

    return Ground(
      child: Stack(
        children: [
          ListView(
            controller: _scroll,
            padding: EdgeInsets.only(
              bottom:
                  (act || up ? 136 : 30) + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _Photo(issue: i, scroll: _scroll),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (i.code != null)
                      Reveal(
                        order: 3,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Row(
                            children: [
                              const AppIcon(
                                'code',
                                size: 18,
                                color: AppColors.skyLight,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  i.code!,
                                  textDirection: TextDirection.ltr,
                                  overflow: TextOverflow.ellipsis,
                                  style: type(
                                    13,
                                    color: AppColors.skyLight,
                                  ).copyWith(fontFamily: AppFonts.mono),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Reveal(
                      order: 4,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Dot(state.color),
                              const SizedBox(width: 8),
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  layoutBuilder: (now, old) => Stack(
                                    alignment: AlignmentDirectional.centerStart,
                                    children: [...old, ?now],
                                  ),
                                  child: Text(
                                    state.text,
                                    key: ValueKey(state.text),
                                    style: type(
                                      14,
                                      weight: w500,
                                      color: state.color,
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                context.t(i.left),
                                style: type(14, weight: w500),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Bar(
                            value: solved ? 100 : i.used,
                            color: solved ? AppColors.green : i.severity.color,
                          ),
                        ],
                      ),
                    ),
                    if (i.reply case final reply? when i.isActive)
                      Reveal(order: 5, child: _ReplyNote(reply)),
                    if (detail.isNotEmpty)
                      Reveal(
                        order: 5,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            detail,
                            style: type(16, line: 24, color: AppColors.soft),
                          ),
                        ),
                      ),
                    if (i.note case final note?)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Row(
                          children: [
                            const AppIcon(
                              'pen',
                              size: 18,
                              color: AppColors.skyLight,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(note, style: type(16, line: 24)),
                            ),
                          ],
                        ),
                      ),
                    if (media.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: MediaStrip(media),
                      ),
                    if (i.blocks.isNotEmpty && !solved)
                      Reveal(
                        order: 6,
                        child: _Chain(issue: i, role: field.role),
                      ),
                    const SizedBox(height: 12),
                    if (!field.isAmir) ...[
                      if (firm != null)
                        Reveal(
                          order: 6,
                          child: RowItem(
                            leading: const Disc(
                              'contractor',
                              color: AppColors.skyLight,
                            ),
                            title: context.t(firm.name),
                            subtitle: Text(context.t(firm.contact)),
                            end: CallBtn(
                              key: const Key('call_firm'),
                              label: l(
                                'Call ${firm.name.en}',
                                'اتصال ${firm.name.ar}',
                              ),
                              onTap: () =>
                                  callNumber(context, firm.contact, firm.phone),
                            ),
                          ),
                        ),
                      Reveal(
                        order: 7,
                        child: RowItem(
                          leading: SizedBox(
                            width: 50,
                            child: Center(
                              child: reporter == null
                                  ? Disc(
                                      i.reporter.isEmpty ? 'code' : 'person',
                                      color: AppColors.skyLight,
                                    )
                                  : Face(reporter, size: 42),
                            ),
                          ),
                          title: reporter != null
                              ? context.t(reporter.name)
                              : i.reporter.isEmpty
                              ? l('QR code', 'رمز QR')
                              : l('Field team', 'الفريق الميداني'),
                          subtitle: Text(
                            '${l('Reported', 'أبلغ')} · ${context.t(i.ago)}',
                          ),
                          end: reporter == null || reporter.phone.isEmpty
                              ? null
                              : CallBtn(
                                  key: const Key('call_reporter'),
                                  label: l(
                                    'Call ${reporter.name.en}',
                                    'اتصال ${reporter.name.ar}',
                                  ),
                                  onTap: () => callNumber(
                                    context,
                                    reporter.name,
                                    reporter.phone,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          PositionedDirectional(
            top: MediaQuery.paddingOf(context).top + 10,
            start: 10,
            child: IconBtn(
              'back',
              key: const Key('back'),
              label: l('Back', 'رجوع'),
              size: 28,
              turn: true,
              color: AppColors.bright,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          if (act)
            ActionBar(
              children: [
                Expanded(
                  child: i.status == IssueStatus.open
                      ? Btn(
                          key: const Key('take'),
                          icon: 'check',
                          label: l('Take it', 'استلام'),
                          busy: _busy,
                          onTap: () => _step(() => field.takeIssue(i.id)),
                        )
                      : Btn(
                          key: const Key('fixed'),
                          kind: BtnKind.green,
                          icon: 'camera',
                          label: l('Fixed', 'تم الإصلاح'),
                          busy: _busy,
                          onTap: () => _fixed(field, i),
                        ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 136,
                  child: Btn(
                    key: const Key('blocked'),
                    kind: BtnKind.soft,
                    icon: 'blocked',
                    label: l('Blocked', 'متعذّر'),
                    onTap: _busy ? null : () => _blocked(field, i),
                  ),
                ),
              ],
            ),
          if (up)
            ActionBar(
              children: [
                Expanded(
                  child: Btn(
                    key: const Key('send_up'),
                    kind: BtnKind.soft,
                    icon: 'send',
                    turnIcon: true,
                    label: l('Send to Camp Manager', 'إرسال إلى مدير المخيم'),
                    onTap: () => _blocked(field, i),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The photo with the title on it. It moves slower than the page, and after
/// a fix it holds both states with a line to drag between them.
class _Photo extends StatelessWidget {
  const _Photo({required this.issue, required this.scroll});

  final Issue issue;
  final ScrollController scroll;

  static const double height = 370;

  @override
  Widget build(BuildContext context) {
    final i = issue;
    final after = [
      for (final s in i.fix)
        if (!s.isVideo) s,
    ];
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            clipper: const _Below(),
            child: AnimatedBuilder(
              animation: scroll,
              builder: (_, child) {
                final y = scroll.hasClients ? scroll.offset : 0.0;
                return Transform.translate(
                  offset: Offset(0, y > 0 ? y * .45 : y),
                  child: Transform.scale(
                    alignment: Alignment.bottomCenter,
                    scale: y < 0 ? 1 - y / height : 1,
                    child: child,
                  ),
                );
              },
              child: Enter(
                duration: const Duration(milliseconds: 1400),
                builder: (_, a, child) => ScaleTransition(
                  scale: Tween(begin: 1.18, end: 1.0).animate(a),
                  child: child,
                ),
                child: after.isEmpty
                    ? Picture(i.photo)
                    : _BeforeAfter(before: i.photo, after: after.first),
              ),
            ),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .3, .55, 1],
                  colors: [
                    Color(0x8C080C14),
                    Color(0x00080C14),
                    Color(0x4D080C14),
                    AppColors.background,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 0,
            child: IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Hero(
                        tag: 'issue-${i.id}',
                        child: FittedBox(
                          child: Disc(
                            i.icon,
                            color: i.severity.color,
                            size: 38,
                            iconSize: 23,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.t(i.severity.label),
                        style: type(15, weight: w500, color: i.severity.color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Reveal(
                    order: 1,
                    child: Text(
                      context.t(i.title),
                      style: type(
                        30,
                        weight: w600,
                        line: 37,
                        color: AppColors.bright,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Reveal(
                    order: 2,
                    child: Row(
                      children: [
                        if (i.campLabel.isNotEmpty) ...[
                          Text(
                            context.l(
                              'Camp ${i.campLabel}',
                              'المخيم ${i.campLabel}',
                            ),
                            style: type(15, color: const Color(0xFFB6C4D6)),
                          ),
                          const SizedBox(width: 8),
                          const Dot(Color(0xFF6B7F99), size: 4),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            context.t(i.spot),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(15, weight: w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clips the slow photo to its box at the bottom, and lets it grow upwards.
class _Below extends CustomClipper<Rect> {
  const _Below();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -size.height, size.width, size.height);

  @override
  bool shouldReclip(_Below old) => false;
}

class _BeforeAfter extends StatefulWidget {
  const _BeforeAfter({required this.before, required this.after});

  final Shot before;
  final Shot after;

  @override
  State<_BeforeAfter> createState() => _BeforeAfterState();
}

class _BeforeAfterState extends State<_BeforeAfter>
    with SingleTickerProviderStateMixin {
  // The line sweeps in once, so it is clear that it moves.
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (isCalm(context)) {
      _c.value = .5;
    } else {
      _c
        ..value = .92
        ..animateTo(.5, curve: Curves.easeInOutCubic);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget tag(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x9E080C14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text, style: type(14, weight: w500, line: 20)),
    );
    // Photos are laid out left to right in both languages.
    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (d) =>
            _c.value = (_c.value + d.delta.dx / box.maxWidth).clamp(.04, .96),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Picture(widget.after),
            AnimatedBuilder(
              animation: _c,
              child: Picture(widget.before),
              builder: (_, child) =>
                  ClipRect(clipper: _LeftPart(_c.value), child: child),
            ),
            AnimatedBuilder(
              animation: _c,
              builder: (_, _) => Stack(
                children: [
                  Positioned(
                    left: box.maxWidth * _c.value - 22,
                    top: 0,
                    bottom: 0,
                    width: 44,
                    child: const _Handle(),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 104,
              left: 14,
              child: tag(context.l('Before', 'قبل')),
            ),
            Positioned(
              top: 104,
              right: 14,
              child: tag(context.l('After', 'بعد')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Container(
        width: 2,
        decoration: const BoxDecoration(
          color: AppColors.skyLight,
          boxShadow: [BoxShadow(color: AppColors.sky, blurRadius: 12)],
        ),
      ),
      Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.skyLight,
          boxShadow: [BoxShadow(color: AppColors.sky, blurRadius: 18)],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.flip(
              flipX: true,
              child: const AppIcon(
                'chevron',
                size: 15,
                color: AppColors.onAccent,
              ),
            ),
            const AppIcon('chevron', size: 15, color: AppColors.onAccent),
          ],
        ),
      ),
    ],
  );
}

class _LeftPart extends CustomClipper<Rect> {
  const _LeftPart(this.v);

  final double v;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * v, size.height);

  @override
  bool shouldReclip(_LeftPart old) => old.v != v;
}

class _ReplyNote extends StatelessWidget {
  const _ReplyNote(this.reply);

  final Reply reply;

  @override
  Widget build(BuildContext context) {
    final color = reply.isSolution ? AppColors.green : AppColors.amber;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Disc(
            reply.isSolution ? 'spark' : 'undo',
            color: color,
            turn: !reply.isSolution,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t(reply.by),
                  style: type(14, line: 19, color: color),
                ),
                Text(context.t(reply.text), style: type(16, line: 23)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Everybody who could not solve it, down to who has it now.
class _Chain extends StatelessWidget {
  const _Chain({required this.issue, required this.role});

  final Issue issue;
  final Role role;

  @override
  Widget build(BuildContext context) {
    final steps = issue.blocks;
    final now = issue.holder == role
        ? context.l('You', 'أنت')
        : context.t(roleLabel(issue.holder));
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Enter(
        delay: const Duration(milliseconds: 350),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeInOutCubic,
        child: Column(
          children: [
            for (final b in steps)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: 28,
                  bottom: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.t(b.role.label),
                            style: type(15, weight: w600, line: 22),
                          ),
                        ),
                        Text(
                          context.t(b.time),
                          style: type(13, color: AppColors.muted),
                        ),
                      ],
                    ),
                    Text(
                      context.t(b.reason),
                      style: type(15, line: 21, color: AppColors.mutedLight),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 28),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  now,
                  style: type(
                    15,
                    weight: w600,
                    line: 22,
                    color: AppColors.purpleSoft,
                  ),
                ),
              ),
            ),
          ],
        ),
        builder: (_, a, child) => AnimatedBuilder(
          animation: a,
          child: child,
          builder: (context, child) => CustomPaint(
            painter: _ChainPainter(
              a.value,
              steps.length,
              Directionality.of(context),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ChainPainter extends CustomPainter {
  const _ChainPainter(this.v, this.steps, this.dir);

  final double v;
  final int steps;
  final TextDirection dir;

  @override
  void paint(Canvas canvas, Size size) {
    final x = dir == TextDirection.rtl ? size.width - 8.0 : 8.0;
    const first = 11.0;
    final last = size.height - 11;
    final gap = (last - first) / steps;
    canvas.drawLine(
      Offset(x, first),
      Offset(x, first + (last - first) * v),
      Paint()
        ..strokeWidth = 1.2
        ..color = AppColors.purple.withValues(alpha: .5),
    );
    for (var i = 0; i <= steps; i++) {
      final at = i / steps;
      if (v < at) break;
      final pop = math.min(1.0, (v - at) * 5 + (v == 1 ? 1 : 0));
      final c = Offset(x, first + gap * i);
      if (i < steps) {
        canvas
          ..drawCircle(
            c,
            9 * pop,
            Paint()
              ..color = AppColors.purple.withValues(alpha: .5)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
          )
          ..drawCircle(c, 5 * pop, Paint()..color = AppColors.purple);
      } else {
        canvas
          ..drawCircle(c, 5 * pop, Paint()..color = AppColors.background)
          ..drawCircle(
            c,
            4.4 * pop,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = AppColors.purple,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_ChainPainter old) => old.v != v || old.steps != steps;
}
