import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/phone/phone.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../state/field_controller.dart';
import '../widgets/done.dart';
import '../widgets/field_scope.dart';
import '../widgets/rows.dart';
import 'capture_page.dart';
import 'home_tab.dart';
import 'issue_page.dart';
import 'list_tabs.dart';
import 'sheets.dart';
import 'task_page.dart';
import 'team_pages.dart';

typedef _Tab = ({String id, String icon, String label, int badge, Widget page});

/// The app of one field role: its tabs and the bar that moves between them.
class FieldShell extends StatefulWidget {
  const FieldShell({
    super.key,
    required this.role,
    required this.onSignOut,
    this.permissions,
    this.controller,
  });

  final Role role;
  final Future<void> Function() onSignOut;

  /// Backend permissions of the signed-in user; the role's defaults if null.
  final List<String>? permissions;

  /// Makes the state; without it the screens show sample data.
  final FieldController Function()? controller;

  @override
  State<FieldShell> createState() => _FieldShellState();
}

class _FieldShellState extends State<FieldShell> {
  late final _field =
      widget.controller?.call() ??
      FieldController(role: widget.role, permissions: widget.permissions);
  int _tab = 0;
  int _from = 0;

  /// Somewhere inside, where pages can be opened from.
  final _inside = GlobalKey();
  StreamSubscription<String>? _events;

  @override
  void initState() {
    super.initState();
    _events = _field.phone?.events.listen((e) {
      if (e.split(':') case [final kind, final id]) unawaited(_show(kind, id));
    });
  }

  /// Opens what a notification was about.
  Future<void> _show(String kind, String id) async {
    while (_field.load != LoadState.ready) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
    }
    final there = await _field.bring(kind, id);
    await WidgetsBinding.instance.endOfFrame;
    final context = _inside.currentContext;
    if (!there || context == null || !context.mounted) return;
    await switch (kind) {
      'issue' => context.openField<void>(IssuePage(id: id)),
      'task' => context.openField<void>(TaskPage(id: id)),
      _ => openNews(context),
    };
  }

  @override
  void dispose() {
    unawaited(_events?.cancel());
    _field.dispose();
    super.dispose();
  }

  void _go(int tab) {
    if (tab == _tab) return;
    setState(() {
      _from = _tab;
      _tab = tab;
    });
  }

  @override
  Widget build(BuildContext context) => FieldScope(
    controller: _field,
    child: _SignOut(
      onSignOut: widget.onSignOut,
      child: ListenableBuilder(
        listenable: _field,
        builder: (context, _) => Builder(
          builder: (context) => switch (_field.load) {
            LoadState.ready => _build(context),
            LoadState.loading => const Ground(
              child: Center(child: Radar(size: 170, fast: true)),
            ),
            LoadState.failed => _NoData(
              onRetry: _field.refresh,
              onSignOut: widget.onSignOut,
            ),
          },
        ),
      ),
    ),
  );

  Future<void> _report(BuildContext context) async {
    final problem = await context.openFieldSheet<Problem>(
      AppColors.sky,
      const ProblemSheet(),
    );
    if (problem == null || !context.mounted) return;
    Issue? issue;
    final result = await context.openField<CaptureResult>(
      CapturePage(
        title: context.t(problem.label),
        place: context.t(_field.me.place),
        sendLabel: context.l('Send', 'إرسال'),
        severity: problem.severity,
        places: _field.reportPlaces,
        send: (r) async {
          issue = await _field.report(
            problem: problem,
            severity: r.severity ?? problem.severity,
            shots: r.shots,
            place: r.place,
            spot: r.spot,
            note: r.note,
          );
          return issue != null;
        },
      ),
    );
    if (result == null || !context.mounted) return;
    final who = roleLabel(issue?.holder);
    _go(1);
    showSent(
      context,
      issue?.id ?? '',
      context.l('The ${who.en} has it.', 'لدى ${who.ar}.'),
    );
  }

  Widget _build(BuildContext context) {
    final l = context.l, amir = _field.isAmir;
    final tabs = <_Tab>[
      if (!amir)
        (
          id: 'home',
          icon: 'dashboard',
          label: l('Home', 'الرئيسية'),
          badge: 0,
          page: const HomeTab(),
        ),
      if (amir)
        (
          id: 'tasks',
          icon: 'tasks',
          label: l('Tasks', 'المهام'),
          badge: 0,
          page: const TasksTab(),
        ),
      (
        id: 'issues',
        icon: 'issue',
        label: amir ? l('Reports', 'بلاغاتي') : l('Issues', 'البلاغات'),
        badge: amir ? 0 : _field.myIssueCount,
        page: const IssuesTab(),
      ),
      if (!amir) ...[
        (
          id: 'tasks',
          icon: 'tasks',
          label: l('Tasks', 'المهام'),
          badge: 0,
          page: const TasksTab(),
        ),
        (
          id: 'team',
          icon: 'people',
          label: l('Team', 'الفريق'),
          badge: 0,
          page: const TeamTab(),
        ),
      ],
    ];
    final way = (_tab > _from ? 1 : -1) * (context.isArabic ? -1 : 1);
    return PopScope(
      // Back goes to the first tab before it leaves the app.
      canPop: _tab == 0,
      onPopInvokedWithResult: (done, _) {
        if (!done) _go(0);
      },
      child: Ground(
        key: _inside,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 460),
              reverseDuration: const Duration(milliseconds: 200),
              layoutBuilder: (now, old) => Stack(
                fit: StackFit.expand,
                children: [
                  for (final w in old)
                    IgnorePointer(
                      key: w.key,
                      child: HeroMode(enabled: false, child: w),
                    ),
                  ?now,
                ],
              ),
              transitionBuilder: (child, a) => AnimatedBuilder(
                key: child.key,
                animation: a,
                child: child,
                builder: (_, child) {
                  if (isCalm(context)) return child!;
                  final leaving = a.status == AnimationStatus.reverse;
                  final v = leaving ? a.value : kEase.transform(a.value);
                  return Opacity(
                    opacity: a.value.clamp(0, 1),
                    child: Transform.translate(
                      offset: Offset((leaving ? -26 : 46) * way * (1 - v), 0),
                      child: Transform.scale(
                        scale: lerpDouble(.97, 1, v),
                        child: child,
                      ),
                    ),
                  );
                },
              ),
              child: KeyedSubtree(
                key: ValueKey(tabs[_tab].id),
                child: tabs[_tab].page,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _NavBar(
                tabs: tabs,
                index: _tab,
                onPick: _go,
                onReport: amir && _field.canReport
                    ? () => _report(context)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nothing could be read yet.
class _NoData extends StatelessWidget {
  const _NoData({required this.onRetry, required this.onSignOut});

  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => Ground(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Disc('broken', color: AppColors.amber, size: 96),
            const SizedBox(height: 10),
            Text(
              context.l('No connection', 'لا يوجد اتصال'),
              style: type(20, weight: w600),
            ),
            const SizedBox(height: 20),
            Btn(
              key: const Key('load_retry'),
              label: context.l('Try again', 'إعادة المحاولة'),
              onTap: onRetry,
            ),
            const SizedBox(height: 10),
            Btn(
              key: const Key('load_sign_out'),
              kind: BtnKind.soft,
              softColor: AppColors.skyPale,
              label: context.l('Sign out', 'تسجيل الخروج'),
              onTap: onSignOut,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Lets the settings page, opened from any tab, sign out.
class _SignOut extends InheritedWidget {
  const _SignOut({required this.onSignOut, required super.child});

  final Future<void> Function() onSignOut;

  static Future<void> Function() of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SignOut>()!.onSignOut;

  @override
  bool updateShouldNotify(_SignOut old) => false;
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.tabs,
    required this.index,
    required this.onPick,
    required this.onReport,
  });

  final List<_Tab> tabs;
  final int index;
  final ValueChanged<int> onPick;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final report = onReport;
    // With the camera in the middle the row has one more place.
    final places = tabs.length + (report == null ? 0 : 1);
    int at(int i) => report != null && i >= 1 ? i + 1 : i;
    return IgnorePointer(
      ignoring: false,
      child: Container(
        height: 112 + bottom,
        padding: EdgeInsets.fromLTRB(10, 34, 10, 10 + bottom),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, .34, .5],
            colors: [
              Color(0x00080C14),
              Color(0xF5080C14),
              AppColors.background,
            ],
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: isCalm(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 520),
                curve: kEase,
                alignment: AlignmentDirectional(
                  at(index) / (places - 1) * 2 - 1,
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / places,
                  heightFactor: 1,
                  child: const TabLight(),
                ),
              ),
            ),
            Row(
              children: [
                for (final (i, t) in tabs.indexed) ...[
                  if (i == 1 && report != null)
                    Expanded(child: _Shoot(onTap: report)),
                  Expanded(
                    child: _NavItem(
                      tab: t,
                      on: i == index,
                      onTap: () => onPick(i),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.tab, required this.on, required this.onTap});

  final _Tab tab;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
    key: Key('tab_${tab.id}'),
    label: tab.badge > 0 ? '${tab.label}, ${tab.badge}' : tab.label,
    selected: on,
    lightRadius: 60,
    onTap: onTap,
    child: ExcludeSemantics(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: on ? 1 : 0),
                duration: const Duration(milliseconds: 460),
                curve: Curves.easeOutBack,
                builder: (_, v, _) => Transform.translate(
                  offset: Offset(0, -2 * v),
                  child: Transform.scale(
                    scale: 1 + .1 * v,
                    child: AppIcon(
                      tab.icon,
                      size: 26,
                      color: Color.lerp(
                        AppColors.muted,
                        AppColors.sky,
                        v.clamp(0, 1),
                      ),
                    ),
                  ),
                ),
              ),
              if (tab.badge > 0)
                PositionedDirectional(
                  top: -6,
                  end: -11,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(tab.badge),
                    tween: Tween(begin: 1.6, end: 1),
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutBack,
                    builder: (_, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '${tab.badge}',
                        style: figure(
                          12,
                          weight: FontWeight.w700,
                          color: const Color(0xFF1B0509),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            tab.label,
            maxLines: 1,
            style: type(
              12,
              weight: w500,
              line: 17,
              color: on ? AppColors.text : AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The Amir's camera button. It breathes.
class _Shoot extends StatelessWidget {
  const _Shoot({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
    child: OverflowBox(
      maxHeight: 80,
      child: Tap(
        key: const Key('report'),
        label: context.l('Report an issue', 'الإبلاغ عن مشكلة'),
        onTap: onTap,
        scale: .9,
        light: Colors.white,
        lightRadius: 60,
        child: Loop(
          period: const Duration(milliseconds: 3200),
          still: .5,
          builder: (_, a, child) => AnimatedBuilder(
            animation: a,
            child: child,
            builder: (_, child) {
              final v = Curves.easeInOut.transform(1 - (a.value * 2 - 1).abs());
              return DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.sky.withValues(alpha: .26 + .24 * v),
                      blurRadius: 24 + 16 * v,
                      spreadRadius: 3 * v,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: child,
              );
            },
          ),
          child: Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.skyLight, AppColors.sky, Color(0xFF1D9BE0)],
              ),
            ),
            child: const AppIcon('camera', size: 32, color: AppColors.onAccent),
          ),
        ),
      ),
    ),
  );
}

/// The scrolling body of a tab.
class TabScroll extends StatelessWidget {
  const TabScroll({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context), field = context.field;
    final body = SingleChildScrollView(
      physics: field.isLive ? const AlwaysScrollableScrollPhysics() : null,
      padding: EdgeInsets.fromLTRB(22, inset.top + 10, 22, 116 + inset.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [const _Strip(), ...children],
      ),
    );
    if (!field.isLive) return body;
    return RefreshIndicator(
      onRefresh: field.refresh,
      color: AppColors.sky,
      backgroundColor: AppColors.sheet,
      edgeOffset: inset.top,
      child: body,
    );
  }
}

/// One line above everything, for what the person should know: something did
/// not go out, there is no connection, or notifications are off.
class _Strip extends StatefulWidget {
  const _Strip();

  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  static const _key = 'notify_later';

  /// Whether the person was asked about notifications and said later.
  static bool? _later;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_later != null) return;
    _later = true;
    context.field.phone?.read(_key).then((kept) {
      _later = kept != null;
      if (mounted) setState(() {});
    }).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final field = context.field, l = context.l;
    final refused = field.waiting.where((w) => w.refused != null).length;
    final waiting = field.waiting.length;
    Widget line(
      String key,
      String text,
      Color color, {
      VoidCallback? onTap,
      Widget? end,
    }) => Row(
      children: [
        Expanded(
          child: Tap(
            key: Key(key),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                text,
                textAlign: end == null ? TextAlign.center : null,
                style: type(14, line: 19, color: color),
              ),
            ),
          ),
        ),
        ?end,
      ],
    );
    void open() =>
        context.openFieldSheet<void>(AppColors.amber, const WaitingSheet());

    if (refused > 0) {
      return line(
        'refused',
        l('$refused could not be sent. Look.', 'تعذّر إرسال $refused. راجع.'),
        AppColors.redSoft,
        onTap: open,
      );
    }
    if (waiting > 0) {
      return line(
        'waiting',
        l(
          '$waiting saved here, waiting for a connection',
          '$waiting محفوظ هنا بانتظار الاتصال',
        ),
        AppColors.amber,
        onTap: open,
      );
    }
    if (field.isStale) {
      return line(
        'stale',
        l(
          'No connection. This may be old.',
          'لا يوجد اتصال. قد تكون البيانات قديمة.',
        ),
        AppColors.amber,
      );
    }
    final state = field.phone?.notifyState;
    final off = state == NotifyState.ask || state == NotifyState.installFirst;
    if (!off || _later != false) return const SizedBox();
    return line(
      'notify_hint',
      l(
        'Get new work as a notification. Turn on',
        'استلم العمل الجديد كإشعار. تفعيل',
      ),
      AppColors.skyLight,
      onTap: () => turnOnNotices(context),
      end: IconBtn(
        'close',
        key: const Key('notify_later'),
        label: l('Later', 'لاحقاً'),
        size: 20,
        onTap: () {
          setState(() => _later = true);
          field.phone?.write(_key, '').ignore();
        },
      ),
    );
  }
}

/// The top of a tab: its name (or the mark), the place, the bell and me.
class TabTop extends StatelessWidget {
  const TabTop({super.key, this.title, this.leading, this.choosePlace = true});

  final String? title;
  final Widget? leading;
  final bool choosePlace;

  @override
  Widget build(BuildContext context) {
    final field = context.field, l = context.l;
    return SizedBox(
      height: 68,
      child: Row(
        children: [
          if (leading != null)
            Expanded(child: leading!)
          else ...[
            Text(
              title!,
              style: type(32, weight: w600, color: AppColors.bright),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: choosePlace && !field.isAmir
                  ? const Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: PlaceChip(),
                    )
                  : const SizedBox(),
            ),
          ],
          const SizedBox(width: 6),
          Stack(
            children: [
              IconBtn(
                'bell',
                key: const Key('bell'),
                label: l('Announcements', 'الإعلانات'),
                size: 25,
                onTap: () => openNews(context),
              ),
              if (field.unread != null)
                PositionedDirectional(
                  top: 9,
                  end: 10,
                  child: IgnorePointer(
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.red,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.red.withValues(alpha: .7),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          Tap(
            key: const Key('me'),
            label: l('Settings', 'الإعدادات'),
            scale: .88,
            lightRadius: 40,
            onTap: () => context.openField<void>(
              SettingsPage(onSignOut: _SignOut.of(context)),
            ),
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: Hero(
                  tag: 'me',
                  child: Material(
                    type: MaterialType.transparency,
                    child: FittedBox(
                      child: Face(field.me, size: 36, presence: false),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
