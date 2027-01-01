import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/phone/phone.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../widgets/done.dart';
import '../widgets/field_scope.dart';
import '../widgets/rows.dart';
import 'sheets.dart';

/// One person: call, message, how their programmes stand, what they do.
class PersonPage extends StatelessWidget {
  const PersonPage({super.key, required this.person});

  final Person person;

  Future<void> _message(BuildContext context) async {
    // Messages inside the app have no backend; the phone writes one instead.
    if (context.field.isLive) return textNumber(context, person.phone);
    final sent = await context.openFieldSheet<bool>(
      AppColors.sky,
      MessageSheet(person: person),
    );
    if (sent != true || !context.mounted) return;
    showDone(
      context,
      title: context.l('Sent', 'تم الإرسال'),
      detail: context.t(person.name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final field = context.field, p = person;
    final l = context.l;
    final tasks = field.openTasksOf(p);
    final late = tasks.where((t) => t.late).length;
    final inset = MediaQuery.paddingOf(context);

    Widget act(Widget button, String label) => Column(
      children: [
        button,
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Text(label, style: type(13, color: AppColors.soft)),
        ),
      ],
    );
    Widget number(int v, String label, [Color color = AppColors.text]) =>
        Expanded(
          child: Column(
            children: [
              CountUp(
                v,
                style: figure(36, weight: FontWeight.w200, color: color),
              ),
              const SizedBox(height: 2),
              Text(label, style: type(13, color: AppColors.muted)),
            ],
          ),
        );

    return Ground(
      child: ListView(
        padding: EdgeInsets.fromLTRB(22, inset.top + 10, 22, 30 + inset.bottom),
        children: [
          Transform.translate(
            offset: Offset(context.isArabic ? 12 : -12, 0),
            child: const BackBar(),
          ),
          Transform.translate(
            offset: const Offset(0, -22),
            child: Column(
              children: [
                Hero(
                  tag: 'person-${p.id}',
                  child: Material(
                    type: MaterialType.transparency,
                    child: FittedBox(child: Face(p, size: 116, ring: true)),
                  ),
                ),
                const SizedBox(height: 14),
                Reveal(
                  order: 1,
                  child: Text(
                    context.t(p.name),
                    textAlign: TextAlign.center,
                    style: type(
                      29,
                      weight: w600,
                      line: 37,
                      color: AppColors.bright,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Reveal(
                  order: 2,
                  child: Text(
                    '${context.t(roleLabel(p.role))} · ${context.t(p.place)}',
                    style: type(15, color: AppColors.mutedLight),
                  ),
                ),
                const SizedBox(height: 18),
                Reveal(
                  order: 3,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      act(
                        CallBtn(
                          key: const Key('person_call'),
                          size: 60,
                          label: l('Call', 'اتصال'),
                          onTap: () => callNumber(context, p.name, p.phone),
                        ),
                        l('Call', 'اتصال'),
                      ),
                      const SizedBox(width: 28),
                      act(
                        CallBtn(
                          key: const Key('person_message'),
                          size: 60,
                          icon: 'chat',
                          color: AppColors.sky,
                          label: l('Message', 'رسالة'),
                          onTap: () => _message(context),
                        ),
                        l('Message', 'رسالة'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Reveal(
                  order: 4,
                  child: Row(
                    children: [
                      number(tasks.length, l('Tasks', 'المهام')),
                      number(
                        late,
                        l('Late', 'متأخرة'),
                        late > 0 ? AppColors.redSoft : AppColors.text,
                      ),
                      number(field.openIssuesOf(p), l('Issues', 'البلاغات')),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                for (final (i, g) in Program.values.indexed)
                  Reveal(
                    order: 5 + i,
                    child: ScoreRow(
                      name: context.t(g.label),
                      score: p.scores[g]!,
                      color: g.color,
                      nameWidth: 84,
                    ),
                  ),
                if (tasks.isNotEmpty) ...[
                  Heading(
                    l('Tasks', 'المهام'),
                    color: AppColors.sky,
                    count: '${tasks.length}',
                  ),
                  for (final (i, t) in tasks.indexed)
                    Reveal(order: 8 + i, child: TaskRow(t, showPerson: false)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Who I am, who I report to, the language, and what may ring.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.onSignOut});

  final Future<void> Function() onSignOut;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _on = {'sla': true, 'issue': true, 'news': true, 'sound': false};
  bool _leaving = false;
  bool _busy = false;

  Future<void> _setPhoto() async {
    final field = context.field;
    final file = await ImagePicker()
        .pickImage(
          source: ImageSource.gallery,
          maxWidth: 1000,
          maxHeight: 1000,
          imageQuality: 88,
        )
        .catchError((_) => null);
    if (file == null || !mounted) return;
    setState(() => _busy = true);
    await context.attempt(() async => field.setPhoto(await file.readAsBytes()));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _install(Phone phone) async {
    if (phone.install == Install.byHand) {
      await context.openFieldSheet<void>(AppColors.sky, const InstallSheet());
    } else {
      await phone.installNow();
      if (mounted) setState(() {});
    }
  }

  bool _warned = false;

  Future<void> _signOut() async {
    if (_leaving) return;
    final left = context.field.waiting.length;
    if (left > 0 && !_warned) {
      _warned = true;
      context.say(
        T(
          '$left not sent yet. They stay on this phone and go out when you sign in here again. Tap once more to sign out.',
          '$left لم تُرسل بعد. ستبقى على هذا الهاتف وتُرسل عند تسجيل دخولك هنا مجدداً. اضغط مرة أخرى للخروج.',
        ),
      );
      return;
    }
    setState(() => _leaving = true);
    try {
      await widget.onSignOut();
    } finally {
      if (mounted) setState(() => _leaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = context.field, me = field.me, boss = field.boss;
    final l = context.l;
    final up = roleLabel(boss?.role);
    final inset = MediaQuery.paddingOf(context);
    final notify = [
      ('sla', l('Late tasks', 'المهام المتأخرة')),
      ('issue', l('Critical issues', 'البلاغات الحرجة')),
      ('news', l('Announcements', 'الإعلانات')),
      ('sound', l('Sound', 'الصوت')),
    ];
    return Ground(
      child: ListView(
        padding: EdgeInsets.fromLTRB(22, inset.top + 10, 22, 24 + inset.bottom),
        children: [
          Transform.translate(
            offset: Offset(context.isArabic ? 12 : -12, 0),
            child: const BackBar(),
          ),
          Transform.translate(
            offset: const Offset(0, -22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Hero(
                    tag: 'me',
                    child: Material(
                      type: MaterialType.transparency,
                      child: FittedBox(
                        child: Face(me, size: 96, ring: true, presence: false),
                      ),
                    ),
                  ),
                ),
                if (field.canSetPhoto)
                  Center(
                    child: _busy
                        ? const SizedBox(height: 44, child: Orbit(size: 24))
                        : IconBtn(
                            'camera',
                            key: const Key('set_photo'),
                            label: l('Change photo', 'تغيير الصورة'),
                            color: AppColors.skyLight,
                            onTap: _setPhoto,
                          ),
                  ),
                const SizedBox(height: 12),
                Reveal(
                  order: 1,
                  child: Text(
                    context.t(me.name),
                    textAlign: TextAlign.center,
                    style: type(
                      26,
                      weight: w600,
                      line: 34,
                      color: AppColors.bright,
                    ),
                  ),
                ),
                Reveal(
                  order: 2,
                  child: Text(
                    '${context.t(field.role.label)} · ${context.t(me.place)}',
                    textAlign: TextAlign.center,
                    style: type(15, color: AppColors.mutedLight),
                  ),
                ),
                const SizedBox(height: 12),
                if (boss != null)
                  Reveal(
                    order: 3,
                    child: RowItem(
                      leading: Face(boss, size: 44),
                      title: context.t(boss.name),
                      subtitle: Text(l('My ${up.en}', up.ar)),
                      end: CallBtn(
                        label: l('Call', 'اتصال'),
                        onTap: () => callNumber(context, boss.name, boss.phone),
                      ),
                    ),
                  ),
                Reveal(
                  order: 4,
                  child: SettingRow(
                    icon: 'globe',
                    label: l('Language', 'اللغة'),
                    end: const LangPick(),
                  ),
                ),
                if (field.phone case final phone?) ...[
                  if (phone.notifyState != NotifyState.no)
                    Reveal(
                      order: 5,
                      child: SettingRow(
                        key: const Key('settings_notify'),
                        icon: 'bell',
                        label: l('Notifications', 'الإشعارات'),
                        toggled: field.notifies,
                        onTap: () => field.notifies
                            ? field.setNotifies(false)
                            : turnOnNotices(context),
                      ),
                    ),
                  if (phone.install != Install.no)
                    Reveal(
                      order: 6,
                      child: SettingRow(
                        key: const Key('settings_install'),
                        icon: 'phone',
                        label: l(
                          'Add to Home Screen',
                          'إضافة إلى الشاشة الرئيسية',
                        ),
                        onTap: () => _install(phone),
                      ),
                    ),
                  if (field.waiting.isNotEmpty)
                    SettingRow(
                      key: const Key('settings_waiting'),
                      icon: 'sla',
                      label: l('Not sent yet', 'لم يُرسل بعد'),
                      end: Text(
                        '${field.waiting.length}',
                        style: figure(18, color: AppColors.amber),
                      ),
                      onTap: () => context.openFieldSheet<void>(
                        AppColors.amber,
                        const WaitingSheet(),
                      ),
                    ),
                ],
                if (!field.isLive)
                  Heading(
                    l('Notify me', 'الإشعارات'),
                    color: AppColors.sky,
                    top: 12,
                  ),
                if (!field.isLive)
                  for (final (i, (id, name)) in notify.indexed)
                    Reveal(
                      order: 5 + i,
                      child: SettingRow(
                        key: Key('notify_$id'),
                        icon: id,
                        label: name,
                        toggled: _on[id],
                        onTap: () => setState(() => _on[id] = !_on[id]!),
                      ),
                    ),
                Heading(
                  l('App', 'التطبيق'),
                  color: const Color(0xFF64809E),
                  top: 12,
                ),
                SettingRow(
                  icon: 'info',
                  label: l('Version', 'الإصدار'),
                  end: Text(
                    '1.0',
                    style: figure(
                      15,
                      weight: FontWeight.w400,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                SettingRow(
                  key: const Key('settings_sign_out'),
                  icon: 'exit',
                  turn: true,
                  color: AppColors.redSoft,
                  textColor: AppColors.redSoft,
                  label: l('Sign out', 'تسجيل الخروج'),
                  onTap: _signOut,
                  end: _leaving
                      ? const Orbit(size: 24, color: AppColors.redSoft)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
