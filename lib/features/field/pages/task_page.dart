import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../widgets/done.dart';
import '../widgets/field_scope.dart';
import '../widgets/media.dart';
import '../widgets/rows.dart';
import 'capture_page.dart';
import 'sheets.dart';
import 'team_pages.dart';

/// One task: how far it is, the list to tick, who does it and who checks it.
class TaskPage extends StatefulWidget {
  const TaskPage({super.key, required this.id});

  final String id;

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  bool _opened = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opened) return;
    _opened = true;
    unawaited(context.field.openTask(widget.id));
  }

  /// Photos of the whole task, or of one tent of its list.
  Future<void> _finish(FieldTask t, [Check? check]) async {
    final field = context.field;
    final result = await context.openField<CaptureResult>(
      CapturePage(
        title: context.t(t.title),
        place: context.t(check?.label ?? t.place),
        sendLabel: check == null
            ? context.l('Finish task', 'إنهاء المهمة')
            : context.l('Send', 'إرسال'),
        withVideo: !field.isLive,
        send: (r) => field.finishTask(t.id, r.shots, check: check),
      ),
    );
    if (result == null || !mounted) return;
    final who = roleLabel(field.person(t.checker)?.role);
    showSent(
      context,
      t.id,
      context.l('${who.en} checks it.', 'يتحقق منه ${who.ar}.'),
    );
  }

  Future<void> _return(FieldTask t) async {
    final field = context.field;
    final done = await context.openFieldSheet<bool>(
      AppColors.amber,
      ReturnSheet(task: t.id, places: field.toCheck(t)),
    );
    if (done != true || !mounted) return;
    showDone(
      context,
      color: AppColors.amber,
      icon: 'undo',
      title: context.l('Sent back', 'تمت الإعادة'),
      detail: switch (field.person(t.assignee)) {
        final p? => context.t(p.name),
        null => null,
      },
    );
  }

  Future<void> _verify(FieldTask t) async {
    final field = context.field;
    setState(() => _busy = true);
    final done = await context.attempt(() => field.verifyTask(t.id));
    if (!mounted) return;
    setState(() => _busy = false);
    if (done != true) return;
    final all = field.task(t.id)?.status == TaskStatus.done;
    if (all) Navigator.of(context).pop();
    showDone(
      context,
      title: all
          ? context.l('Task done', 'تم إنجاز المهمة')
          : context.l('Checked', 'تم التحقق'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final field = context.field;
    final t = field.task(widget.id);
    if (t == null) return const Ground(child: SizedBox());
    final l = context.l;
    final color = t.status == TaskStatus.done
        ? AppColors.green
        : t.program.color;
    final finish = field.canFinish(t), verify = field.canVerify(t);
    final photos = t.photos.where((s) => !s.isVideo).toList();
    final photo = photos.firstOrNull;
    final inset = MediaQuery.paddingOf(context);

    Widget person(int order, String id, String role) {
      final p = field.person(id);
      final open = p?.role != null && p!.role!.index < field.role.index;
      return Reveal(
        order: order,
        child: RowItem(
          leading: p == null
              ? const Disc('person', color: AppColors.sky, size: 46)
              : Face(p, size: 46),
          title: p != null
              ? context.t(p.name)
              : id.isEmpty
              ? l('Nobody yet', 'لا أحد بعد')
              : 'GPM',
          subtitle: Text(role),
          end: open
              ? const AppIcon(
                  'chevron',
                  size: 20,
                  turn: true,
                  color: AppColors.mutedLight,
                )
              : null,
          onTap: open
              ? () => context.openField<void>(PersonPage(person: p))
              : null,
        ),
      );
    }

    return Ground(
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(
              22,
              inset.top + 10,
              22,
              (finish || verify ? 136 : 30) + inset.bottom,
            ),
            children: [
              Transform.translate(
                offset: Offset(context.isArabic ? 12 : -12, 0),
                child: const BackBar(),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Hero(
                    tag: 'task-${t.id}',
                    child: FittedBox(
                      child: Ring(
                        value: t.progress,
                        color: color,
                        size: 92,
                        width: 3,
                        child: AppIcon(
                          t.program.icon,
                          size: 42,
                          color: color,
                          draw: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Reveal(
                      order: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.t(t.program.label),
                            style: type(15, weight: w500, color: color),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.t(t.title),
                            style: type(
                              27,
                              weight: w600,
                              line: 34,
                              color: AppColors.bright,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Reveal(
                order: 2,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.t(t.place),
                        style: type(14, color: AppColors.muted),
                      ),
                    ),
                    Text(
                      context.t(t.due),
                      style: type(
                        14,
                        weight: w500,
                        color: t.late ? AppColors.redSoft : AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              if (t.back case final why? when t.status == TaskStatus.open)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Row(
                    key: const Key('task_back'),
                    children: [
                      const AppIcon('undo', size: 20, color: AppColors.amber),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          why,
                          style: type(16, line: 23, color: AppColors.amber),
                        ),
                      ),
                    ],
                  ),
                ),
              if (photo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Reveal(
                    order: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: SizedBox(
                        height: 260,
                        child: Enter(
                          duration: const Duration(milliseconds: 1500),
                          builder: (_, a, child) => ScaleTransition(
                            scale: Tween(begin: 1.2, end: 1.0).animate(a),
                            child: child,
                          ),
                          child: Picture(photo, label: l('Photo', 'صورة')),
                        ),
                      ),
                    ),
                  ),
                ),
              if (photos.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: MediaStrip(photos),
                ),
              if (t.checklist.isNotEmpty) ...[
                Heading(
                  field.ticksWithPhoto
                      ? l('Places', 'الأماكن')
                      : l('Checklist', 'قائمة التحقق'),
                  color: color,
                  count: '${t.ticked}/${t.checklist.length}',
                ),
                const SizedBox(height: 4),
                for (final (i, c) in t.checklist.indexed)
                  Reveal(
                    order: 3 + i,
                    child: _CheckRow(
                      key: Key('check_$i'),
                      check: c,
                      camera: field.ticksWithPhoto && field.canTick(t, c),
                      onTap: !field.canTick(t, c)
                          ? null
                          : field.ticksWithPhoto
                          ? () => _finish(t, c)
                          : () => field.toggleCheck(t.id, i),
                    ),
                  ),
              ],
              Heading(l('People', 'الأشخاص'), color: const Color(0xFF64809E)),
              person(6, t.assignee, l('Does it', 'المسؤول')),
              person(7, t.checker, l('Checks it', 'المتحقق')),
            ],
          ),
          if (finish)
            ActionBar(
              children: [
                Expanded(
                  child: Btn(
                    key: const Key('task_finish'),
                    icon: t.unticked > 0 ? null : 'camera',
                    label: t.unticked > 0
                        ? l('${t.unticked} left', 'متبقي ${t.unticked}')
                        : l('Finish with photo', 'إنهاء بصورة'),
                    onTap: t.unticked > 0 ? null : () => _finish(t),
                  ),
                ),
              ],
            ),
          if (verify)
            ActionBar(
              children: [
                Expanded(
                  child: Btn(
                    key: const Key('task_verify'),
                    kind: BtnKind.green,
                    icon: 'check',
                    label: l('Looks good', 'اعتماد'),
                    busy: _busy,
                    onTap: () => _verify(t),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 136,
                  child: Btn(
                    key: const Key('task_return'),
                    kind: BtnKind.soft,
                    softColor: AppColors.amber,
                    icon: 'undo',
                    label: l('Send back', 'إعادة'),
                    onTap: _busy ? null : () => _return(t),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    super.key,
    required this.check,
    required this.onTap,
    this.camera = false,
  });

  final Check check;
  final VoidCallback? onTap;

  /// Whether a tap opens the camera.
  final bool camera;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    checked: check.done,
    light: AppColors.green,
    scale: .985,
    child: SizedBox(
      height: 60,
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: check.done ? 1 : 0),
            duration: isCalm(context)
                ? Duration.zero
                : const Duration(milliseconds: 460),
            builder: (_, v, _) => CustomPaint(
              size: const Size.square(30),
              painter: _TickPainter(v),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 320),
              style: DefaultTextStyle.of(context).style.merge(
                type(17, color: check.done ? AppColors.muted : AppColors.text),
              ),
              child: Text(
                context.t(check.label),
                maxLines: check.note == null ? 2 : 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (check.note case final note?)
            Flexible(
              child: Text(
                context.t(note),
                maxLines: 2,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: type(13, line: 17, color: AppColors.amber),
              ),
            ),
          if (camera) const AppIcon('camera', color: AppColors.skyLight),
        ],
      ),
    ),
  );
}

/// The circle fills from the middle, the tick draws, one wave goes out.
class _TickPainter extends CustomPainter {
  const _TickPainter(this.v);

  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    if (v < 1) {
      canvas.drawCircle(
        c,
        r - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x6B94BEE6),
      );
    }
    if (v <= 0) return;
    canvas.drawCircle(
      c,
      r * Curves.easeOutBack.transform((v / .6).clamp(0, 1)),
      Paint()..color = AppColors.green,
    );
    if (v < 1) {
      canvas.drawCircle(
        c,
        r * (1 + .8 * v),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * (1 - v)
          ..color = AppColors.green.withValues(alpha: 1 - v),
      );
    }
    canvas
      ..translate(c.dx - 10, c.dy - 10)
      ..scale(20 / 24);
    canvas.drawPath(
      trimmed(
        svgPath('M5.5 12.5l4.2 4.2 8.8-9.400'),
        ((v - .4) / .6).clamp(0, 1),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.onAccent.withValues(alpha: v > .4 ? 1 : 0),
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.v != v;
}
