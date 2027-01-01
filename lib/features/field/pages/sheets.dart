import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../../../core/phone/phone.dart';
import '../data/choices.dart';
import '../data/outbox.dart';
import '../models/field_models.dart';
import '../state/field_controller.dart';
import '../widgets/done.dart';
import '../widgets/field_scope.dart';
import '../widgets/rows.dart';

class _Head extends StatelessWidget {
  const _Head(this.title, {this.extra});

  final String title;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type(24, weight: w600, color: AppColors.bright),
          ),
        ),
        ?extra,
        IconBtn(
          'close',
          key: const Key('sheet_close'),
          label: context.l('Close', 'إغلاق'),
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

/// A large glowing choice.
class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.height,
    required this.iconSize,
    required this.onTap,
    this.selected,
  });

  final String icon;
  final String label;
  final Color color;
  final double height;
  final double iconSize;
  final bool? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final on = selected ?? false;
    final ink = on ? const Color(0xFF0B0718) : color;
    return Tap(
      onTap: onTap,
      label: label,
      selected: selected,
      light: color,
      scale: .94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        height: height,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: RadialGradient(
            center: const Alignment(0, -.32),
            radius: 1,
            colors: on
                ? [color, color]
                : [
                    Color.alphaBlend(
                      color.withValues(alpha: .27),
                      AppColors.sheet,
                    ),
                    const Color(0xFF0B1322),
                  ],
          ),
          boxShadow: [
            if (on)
              BoxShadow(color: color.withValues(alpha: .4), blurRadius: 26),
          ],
        ),
        child: ExcludeSemantics(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(icon, size: iconSize, color: ink, draw: true),
              SizedBox(height: iconSize * .26),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: type(
                  iconSize > 40 ? 18 : 16,
                  weight: iconSize > 40 ? w600 : w500,
                  color: on ? ink : AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two tiles in a row, each a beat after the last.
class _Tiles extends StatelessWidget {
  const _Tiles(this.tiles);

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < tiles.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            children: [
              Expanded(
                child: Reveal(order: i + 2, dy: 40, child: tiles[i]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Reveal(order: i + 3, dy: 40, child: tiles[i + 1]),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Why an issue cannot be solved: one tap or a few words. Returns the reason.
class ReasonSheet extends StatefulWidget {
  const ReasonSheet({super.key});

  @override
  State<ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<ReasonSheet> {
  final _text = TextEditingController();
  Reason? _reason;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final words = _text.text.trim(), r = _reason?.label;
    Navigator.of(context).pop(
      r == null
          ? T.same(words)
          : words.isEmpty
          ? r
          : T('${r.en} · $words', '${r.ar} · $words'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final to = roleLabel(context.field.next);
    final ready = _reason != null || _text.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(context.l('What stops you?', 'ما الذي يمنع الحل؟')),
        const SizedBox(height: 4),
        _Tiles([
          for (final (i, r) in Choices.reasons.indexed)
            _Tile(
              key: Key('reason_$i'),
              icon: r.icon,
              label: context.t(r.label),
              color: AppColors.purple,
              height: 112,
              iconSize: 38,
              selected: _reason == r,
              onTap: () => setState(() => _reason = _reason == r ? null : r),
            ),
        ]),
        LineField(
          fieldKey: const Key('reason_text'),
          icon: 'pen',
          hint: context.l('Or write it', 'أو اكتب السبب'),
          controller: _text,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        Btn(
          key: const Key('reason_send'),
          kind: BtnKind.purple,
          icon: 'send',
          turnIcon: true,
          label: context.l('Send to ${to.en}', 'إرسال إلى ${to.ar}'),
          onTap: ready ? _send : null,
        ),
      ],
    );
  }
}

/// What an Amir reports. Returns the kind of problem.
class ProblemSheet extends StatelessWidget {
  const ProblemSheet({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Head(context.l('What is wrong?', 'ما المشكلة؟')),
      const SizedBox(height: 6),
      _Tiles([
        for (final (i, p) in Choices.problems.indexed)
          _Tile(
            key: Key('problem_$i'),
            icon: p.icon,
            label: context.t(p.label),
            color: p.severity.color,
            height: 150,
            iconSize: 54,
            onTap: () => Navigator.of(context).pop(p),
          ),
      ]),
    ],
  );
}

class NewsSheet extends StatelessWidget {
  const NewsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final field = context.field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(
          context.l('Announcements', 'الإعلانات'),
          extra: field.canPublish
              ? IconBtn(
                  'plus',
                  key: const Key('news_new'),
                  label: context.l('New announcement', 'إعلان جديد'),
                  color: AppColors.sky,
                  size: 26,
                  onTap: () => Navigator.of(context).pop(true),
                )
              : null,
        ),
        const SizedBox(height: 6),
        for (final (i, n) in field.news.indexed)
          Reveal(
            order: i + 1,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              opacity: n.read ? .68 : 1,
              child: RowItem(
                leading: Disc(
                  n.urgent ? 'issue' : 'news',
                  color: n.urgent ? AppColors.red : AppColors.purple,
                ),
                title: context.t(n.title),
                wrapTitle: true,
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (context.t(n.body).isNotEmpty)
                      Text(
                        context.t(n.body),
                        maxLines: 6,
                        style: type(15, line: 21, color: AppColors.mutedLight),
                      ),
                    const SizedBox(height: 2),
                    Text(context.t(n.time)),
                  ],
                ),
                end: n.read
                    ? null
                    : IconBtn(
                        'check',
                        key: Key('news_read_${n.id}'),
                        label: context.l('Got it', 'قرأت وفهمت'),
                        color: AppColors.green,
                        onTap: () =>
                            context.attempt(() => field.markRead(n.id)),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens the announcements, and the form for a new one from there.
Future<void> openNews(BuildContext context) async {
  final compose = await context.openFieldSheet<bool>(
    AppColors.purple,
    const NewsSheet(),
  );
  if (compose != true || !context.mounted) return;
  final sent = await context.openFieldSheet<bool>(
    AppColors.purple,
    const ComposeSheet(),
  );
  if (sent != true || !context.mounted) return;
  showDone(
    context,
    title: context.l('Published', 'تم النشر'),
    detail: context.l(
      'All of ${context.field.me.place.en} sees it.',
      'يراه كل من في ${context.field.me.place.ar}.',
    ),
  );
}

class ComposeSheet extends StatefulWidget {
  const ComposeSheet({super.key});

  @override
  State<ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends State<ComposeSheet> {
  final _title = TextEditingController(), _body = TextEditingController();
  bool _urgent = false;
  bool _busy = false;
  T? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final field = context.field;
    setState(() {
      _busy = true;
      _error = null;
    });
    var sent = false;
    try {
      sent = await field.publish(
        title: _title.text,
        body: _body.text,
        urgent: _urgent,
      );
    } on FieldFailure catch (e) {
      _error = e.message;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (sent) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final place = context.field.me.place;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(context.l('New announcement', 'إعلان جديد')),
        LineField(
          fieldKey: const Key('news_title'),
          hint: context.l('Title', 'العنوان'),
          controller: _title,
          action: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          top: 6,
        ),
        LineField(
          fieldKey: const Key('news_body'),
          hint: context.l('Message', 'النص'),
          controller: _body,
          lines: 3,
          top: 6,
        ),
        const SizedBox(height: 8),
        SettingRow(
          icon: 'issue',
          label: context.l('Urgent', 'عاجل'),
          toggled: _urgent,
          onTap: () => setState(() => _urgent = !_urgent),
        ),
        if (_error case final e?)
          Text(context.t(e), style: type(15, color: AppColors.redSoft)),
        const SizedBox(height: 14),
        Btn(
          key: const Key('news_publish'),
          icon: 'send',
          turnIcon: true,
          label: context.l('Publish to ${place.en}', 'نشر إلى ${place.ar}'),
          busy: _busy,
          onTap: _title.text.trim().isEmpty ? null : _publish,
        ),
      ],
    );
  }
}

/// A message to one person. Returns true when it is sent.
class MessageSheet extends StatefulWidget {
  const MessageSheet({super.key, required this.person});

  final Person person;

  @override
  State<MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends State<MessageSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Head(context.t(widget.person.name)),
      LineField(
        fieldKey: const Key('message_text'),
        hint: context.l('Message', 'الرسالة'),
        controller: _text,
        lines: 3,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        top: 6,
      ),
      const SizedBox(height: 20),
      Btn(
        key: const Key('message_send'),
        icon: 'send',
        turnIcon: true,
        label: context.l('Send', 'إرسال'),
        onTap: _text.text.trim().isEmpty
            ? null
            : () => Navigator.of(context).pop(true),
      ),
    ],
  );
}

/// Name, hairline and score of a region, camp or block.
class ScoreRow extends StatelessWidget {
  const ScoreRow({
    super.key,
    required this.name,
    required this.score,
    this.color,
    this.nameWidth = 92,
    this.height = 42,
    this.end,
  });

  final String name;
  final int score;
  final Color? color;
  final double nameWidth;
  final double height;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.score(score);
    return SizedBox(
      height: height,
      child: Row(
        children: [
          SizedBox(
            width: nameWidth,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type(16, weight: w500, color: AppColors.soft),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Bar(value: score, color: c),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 38,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: CountUp(score, style: figure(18, color: c)),
            ),
          ),
          ?end,
        ],
      ),
    );
  }
}

class RegionSheet extends StatelessWidget {
  const RegionSheet({super.key, required this.region});

  final Place region;

  @override
  Widget build(BuildContext context) {
    Person? boss;
    for (final p in context.field.team) {
      if (p.role == Role.sup && p.region == region.id) boss = p;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(
          context.t(region.name),
          extra: Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: Text(
              '${region.score}%',
              textDirection: TextDirection.ltr,
              style: figure(26, color: AppColors.score(region.score)),
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (boss case final p?)
          RowItem(
            leading: Face(p, size: 46),
            title: context.t(p.name),
            subtitle: Text(context.t(roleLabel(p.role))),
            end: const AppIcon(
              'chevron',
              size: 20,
              turn: true,
              color: AppColors.mutedLight,
            ),
            onTap: () => Navigator.of(context).pop(p),
          ),
        for (final (i, c) in context.field.campsOf(region).indexed)
          Reveal(
            order: i + 1,
            child: ScoreRow(
              name: c.short,
              score: c.score,
              nameWidth: 62,
              height: 40,
            ),
          ),
      ],
    );
  }
}

/// Chooses the region, camp or block the lists show.
class PlaceSheet extends StatelessWidget {
  const PlaceSheet({super.key});

  static T allOf(FieldController field) => switch (field.role) {
    Role.gm => const T('All regions', 'كل المناطق'),
    Role.sup => const T('All camps', 'كل المخيمات'),
    _ when field.isLive => const T('All tents', 'كل الخيام'),
    _ => const T('All blocks', 'كل المجمعات'),
  };

  @override
  Widget build(BuildContext context) {
    final field = context.field;
    final all = [Place('', allOf(field), field.score.total), ...field.places];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(
          context.t(switch (field.role) {
            Role.gm => const T('Region', 'المنطقة'),
            Role.sup => const T('Camp', 'المخيم'),
            _ when field.isLive => const T('Tent', 'الخيمة'),
            _ => const T('Block', 'المجمع'),
          }),
        ),
        const SizedBox(height: 4),
        for (final (i, p) in all.indexed)
          Reveal(
            order: i + 1,
            child: Tap(
              key: Key('place_${p.id}'),
              selected: (field.place?.id ?? '') == p.id,
              onTap: () {
                field.selectPlace(p.id.isEmpty ? null : p.id);
                Navigator.of(context).pop();
              },
              child: ScoreRow(
                name: context.t(p.name),
                score: p.score,
                nameWidth: 118,
                height: 54,
                end: SizedBox(
                  width: 36,
                  child: (field.place?.id ?? '') == p.id
                      ? const Center(
                          child: AppIcon(
                            'check',
                            size: 22,
                            color: AppColors.sky,
                            draw: true,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Icon, words, and a switch or a value.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.label,
    this.toggled,
    this.onTap,
    this.end,
    this.color = AppColors.skyLight,
    this.textColor = AppColors.text,
    this.turn = false,
  });

  final String icon;
  final String label;
  final bool? toggled;
  final VoidCallback? onTap;
  final Widget? end;
  final Color color;
  final Color textColor;
  final bool turn;

  @override
  Widget build(BuildContext context) {
    final row = SizedBox(
      height: 58,
      child: Row(
        children: [
          AppIcon(icon, color: color, turn: turn),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type(17, color: textColor),
            ),
          ),
          if (toggled != null) Toggle(on: toggled!),
          ?end,
        ],
      ),
    );
    return onTap == null
        ? row
        : Tap(onTap: onTap, toggled: toggled, scale: .985, child: row);
  }
}

/// What is missing in work that was sent in to be checked, and where.
class ReturnSheet extends StatefulWidget {
  const ReturnSheet({super.key, required this.task, required this.places});

  final String task;
  final List<Check> places;

  @override
  State<ReturnSheet> createState() => _ReturnSheetState();
}

class _ReturnSheetState extends State<ReturnSheet> {
  final _text = TextEditingController();
  late final _chosen = {for (final p in widget.places) p.id!};
  bool _busy = false;
  T? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final field = context.field;
    setState(() {
      _busy = true;
      _error = null;
    });
    var done = false;
    try {
      done = await field.returnTask(
        widget.task,
        _text.text,
        places: widget.places.isEmpty ? null : _chosen,
      );
    } on FieldFailure catch (e) {
      _error = e.message;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final many = widget.places.length > 1;
    final ready = _text.text.trim().isNotEmpty && (!many || _chosen.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(context.l('What is missing?', 'ما الناقص؟')),
        if (many)
          for (final (i, p) in widget.places.indexed)
            SettingRow(
              key: Key('return_place_$i'),
              icon: 'camp',
              label: context.t(p.label),
              toggled: _chosen.contains(p.id),
              onTap: () => setState(
                () => _chosen.contains(p.id)
                    ? _chosen.remove(p.id)
                    : _chosen.add(p.id!),
              ),
            ),
        LineField(
          fieldKey: const Key('return_text'),
          icon: 'pen',
          hint: context.l('In a few words', 'بكلمات قليلة'),
          controller: _text,
          lines: 2,
          onChanged: (_) => setState(() {}),
        ),
        if (_error case final e?)
          Text(context.t(e), style: type(15, color: AppColors.redSoft)),
        const SizedBox(height: 20),
        Btn(
          key: const Key('return_send'),
          kind: BtnKind.purple,
          icon: 'undo',
          label: context.l('Send back', 'إعادة'),
          busy: _busy,
          onTap: ready ? _send : null,
        ),
      ],
    );
  }
}

/// What was done here and is not in the backend yet.
class WaitingSheet extends StatelessWidget {
  const WaitingSheet({super.key});

  static T _work(Work w) => switch (w) {
    Work.report => const T('Report', 'بلاغ'),
    Work.take => const T('Taken', 'استلام'),
    Work.fix => const T('Fixed', 'إصلاح'),
    Work.block => const T('Blocked', 'متعذّر'),
    Work.finish => const T('Finished', 'إنجاز'),
    Work.read => const T('Read', 'قراءة'),
  };

  @override
  Widget build(BuildContext context) {
    final field = context.field, l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(l('Not sent yet', 'لم يُرسل بعد')),
        const SizedBox(height: 6),
        if (field.waiting.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
              l('Everything is sent.', 'تم إرسال كل شيء.'),
              style: type(16, color: AppColors.mutedLight),
            ),
          ),
        for (final w in field.waiting)
          RowItem(
            key: Key('waiting_${w.id}'),
            leading: Disc(
              w.refused == null ? 'sla' : 'issue',
              color: w.refused == null ? AppColors.amber : AppColors.red,
            ),
            title: context.t(w.title),
            subtitle: Text(
              '${context.t(_work(w.work))} · ${w.refused == null ? l('Waits for a connection', 'بانتظار الاتصال') : context.t(w.refused!)}',
            ),
            end: w.refused == null
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconBtn(
                        'send',
                        label: l('Try again', 'إعادة المحاولة'),
                        color: AppColors.sky,
                        onTap: () => field.sendAgain(w),
                      ),
                      IconBtn(
                        'close',
                        label: l('Delete', 'حذف'),
                        color: AppColors.redSoft,
                        onTap: () => field.forget(w),
                      ),
                    ],
                  ),
          ),
      ],
    );
  }
}

/// How the app gets onto the Home Screen of an iPhone, where only the person
/// can do it.
class InstallSheet extends StatelessWidget {
  const InstallSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(l('Add to Home Screen', 'إضافة إلى الشاشة الرئيسية')),
        const SizedBox(height: 6),
        for (final (i, step) in [
          l(
            'Tap the share button of the browser.',
            'اضغط زر المشاركة في المتصفح.',
          ),
          l(
            'Choose “Add to Home Screen”.',
            'اختر «إضافة إلى الشاشة الرئيسية».',
          ),
          l(
            'Open HAJJ 360 from there, sign in, and turn notifications on.',
            'افتح HAJJ 360 من هناك وسجّل الدخول وفعّل الإشعارات.',
          ),
        ].indexed)
          Reveal(
            order: i + 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${i + 1}',
                      style: figure(30, color: AppColors.sky),
                    ),
                  ),
                  Expanded(child: Text(step, style: type(17, line: 24))),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          l('Needs iOS 16.4 or newer.', 'يتطلب iOS 16.4 أو أحدث.'),
          style: type(13, color: AppColors.muted),
        ),
      ],
    );
  }
}

/// Turns notifications on, or shows what has to happen first. Has to run
/// straight from a tap.
Future<void> turnOnNotices(BuildContext context) async {
  final field = context.field;
  switch (field.phone?.notifyState) {
    case NotifyState.installFirst:
      await context.openFieldSheet<void>(AppColors.sky, const InstallSheet());
    case NotifyState.refused:
      context.say(
        const T(
          'Blocked. Allow notifications for this app in the settings of the phone.',
          'محظورة. اسمح بإشعارات هذا التطبيق من إعدادات الهاتف.',
        ),
      );
    case NotifyState.ask || NotifyState.allowed:
      await field.setNotifies(true);
    case NotifyState.no || null:
      context.say(
        const T(
          'This browser has no notifications.',
          'هذا المتصفح لا يدعم الإشعارات.',
        ),
      );
  }
}
