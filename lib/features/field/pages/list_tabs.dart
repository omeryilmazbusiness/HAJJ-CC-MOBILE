import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../widgets/done.dart';
import '../widgets/field_scope.dart';
import '../widgets/rows.dart';
import 'field_shell.dart';
import 'sheets.dart';
import 'team_pages.dart';

/// Changes the list under the figures: the old one sinks, the new one rises.
class _Swap extends StatelessWidget {
  const _Swap({required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 340),
    reverseDuration: const Duration(milliseconds: 140),
    layoutBuilder: (now, old) => Stack(
      alignment: Alignment.topCenter,
      children: [
        for (final w in old)
          Positioned(left: 0, right: 0, top: 0, child: IgnorePointer(child: w)),
        ?now,
      ],
    ),
    child: KeyedSubtree(key: ValueKey(id), child: child),
  );
}

class IssuesTab extends StatefulWidget {
  const IssuesTab({super.key});

  @override
  State<IssuesTab> createState() => _IssuesTabState();
}

class _IssuesTabState extends State<IssuesTab> {
  String _show = 'mine';

  @override
  Widget build(BuildContext context) {
    final field = context.field, l = context.l, amir = field.isAmir;
    final all = field.issues(filtered: true);
    List<Issue> where(bool Function(Issue) f) => all.where(f).toList();
    final sets = {
      'mine': where((i) => amir ? i.isActive : field.isMine(i)),
      if (!amir) 'team': where((i) => i.isActive && !field.isMine(i)),
      if (!amir)
        'blocked': where(
          (i) => i.blocks.isNotEmpty && i.status != IssueStatus.solved,
        ),
      'review': where((i) => i.status == IssueStatus.inReview),
      'solved': where((i) => i.status == IssueStatus.solved),
    };
    final names = {
      'mine': amir ? l('Open', 'مفتوحة') : l('Mine', 'لديّ'),
      'team': l('Team', 'الفريق'),
      'blocked': l('Blocked', 'متعذّر'),
      'review': l('Review', 'مراجعة'),
      'solved': l('Solved', 'محلولة'),
    };
    final list = sets[_show]!;
    var order = 1;
    return TabScroll(
      children: [
        TabTop(title: amir ? l('Reports', 'بلاغاتي') : l('Issues', 'البلاغات')),
        Figs(
          selected: _show,
          onPick: (id) => setState(() => _show = id),
          items: [
            for (final e in sets.entries)
              (
                id: e.key,
                label: names[e.key]!,
                value: e.value.length,
                color: switch (e.key) {
                  'blocked' => AppColors.purple,
                  'solved' => AppColors.green,
                  _ => AppColors.sky,
                },
              ),
          ],
        ),
        _Swap(
          id: _show,
          child: list.isEmpty
              ? const AllClear()
              : Column(
                  children: [
                    for (final s in Severity.values)
                      if (list.any((i) => i.severity == s))
                        Group(
                          key: ValueKey(s),
                          title: context.t(s.label),
                          color: s.color,
                          order: order++,
                          children: [
                            for (final i in list)
                              if (i.severity == s) IssueRow(i),
                          ],
                        ),
                  ],
                ),
        ),
      ],
    );
  }
}

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  String _show = 'mine';

  @override
  Widget build(BuildContext context) {
    final field = context.field, l = context.l, amir = field.isAmir;
    final all = field.tasks(filtered: true);
    List<FieldTask> where(bool Function(FieldTask) f) => all.where(f).toList();
    bool open(FieldTask t) => t.status == TaskStatus.open;
    bool mine(FieldTask t) => t.assignee == field.me.id;
    final sets = {
      'mine': where((t) => open(t) && mine(t)),
      if (!amir) 'team': where((t) => open(t) && !mine(t)),
      'late': where((t) => open(t) && t.late),
      'check': where((t) => t.status == TaskStatus.toCheck),
      'done': where((t) => t.status == TaskStatus.done),
    };
    final names = {
      'mine': amir ? l('To do', 'للتنفيذ') : l('Mine', 'لديّ'),
      'team': l('Team', 'الفريق'),
      'late': l('Late', 'متأخرة'),
      'check': amir ? l('Sent', 'مُرسلة') : l('To check', 'للتحقق'),
      'done': l('Done', 'منجزة'),
    };
    final list = sets[_show]!
      ..sort((a, b) => (b.late ? 1 : 0) - (a.late ? 1 : 0));
    var order = 1;
    return TabScroll(
      children: [
        TabTop(title: l('Tasks', 'المهام')),
        Figs(
          selected: _show,
          onPick: (id) => setState(() => _show = id),
          items: [
            for (final e in sets.entries)
              (
                id: e.key,
                label: names[e.key]!,
                value: e.value.length,
                color: switch (e.key) {
                  'late' => AppColors.red,
                  'check' => AppColors.purple,
                  'done' => AppColors.green,
                  _ => AppColors.sky,
                },
              ),
          ],
        ),
        _Swap(
          id: _show,
          child: list.isEmpty
              ? const AllClear()
              : Column(
                  children: [
                    for (final p in Program.values)
                      if (list.any((t) => t.program == p))
                        Group(
                          key: ValueKey(p),
                          title: context.t(p.label),
                          color: p.color,
                          order: order++,
                          children: [
                            for (final t in list)
                              if (t.program == p) TaskRow(t),
                          ],
                        ),
                  ],
                ),
        ),
      ],
    );
  }
}

class TeamTab extends StatefulWidget {
  const TeamTab({super.key});

  @override
  State<TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends State<TeamTab> {
  final _search = TextEditingController();
  String _show = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = context.field, l = context.l;
    final team = field.team;
    int count(Role r) => team.where((p) => p.role == r).length;
    final figs = <Fig>[
      (
        id: 'all',
        label: l('All', 'الكل'),
        value: team.length,
        color: AppColors.sky,
      ),
      for (final (r, name) in [
        (Role.sup, l('Supervisors', 'المشرفون')),
        (Role.cm, l('Managers', 'المديرون')),
        (Role.amir, l('Amirs', 'الأمراء')),
      ])
        if (count(r) > 0)
          (id: r.name, label: name, value: count(r), color: AppColors.sky),
    ];
    final words = _search.text.trim().toLowerCase();
    final seen = [
      for (final p in team)
        if ((_show == 'all' || p.role?.name == _show) &&
            '${p.name.en} ${p.name.ar} ${p.place.en} ${p.place.ar}'
                .toLowerCase()
                .contains(words))
          p,
    ];
    return TabScroll(
      children: [
        TabTop(title: l('Team', 'الفريق'), choosePlace: false),
        if (figs.length > 2)
          Figs(
            items: figs,
            selected: _show,
            onPick: (id) => setState(() => _show = id),
          ),
        LineField(
          fieldKey: const Key('team_search'),
          icon: 'search',
          hint: l('Name or camp', 'الاسم أو المخيم'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          top: 4,
        ),
        const SizedBox(height: 8),
        _Swap(
          id: _show,
          child: seen.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Text(
                    l('Nobody found', 'لا أحد'),
                    style: type(16, color: AppColors.muted),
                  ),
                )
              : Column(
                  children: [
                    for (final (i, p) in seen.indexed)
                      Reveal(
                        key: ValueKey(p.id),
                        order: i + 1,
                        child: _PersonRow(p),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow(this.person);

  final Person person;

  @override
  Widget build(BuildContext context) {
    final p = person;
    final late = context.field.openTasksOf(p).where((t) => t.late).length;
    return RowItem(
      key: Key('person_${p.id}'),
      minHeight: 78,
      onTap: () => context.openField<void>(PersonPage(person: p)),
      leading: Hero(
        tag: 'person-${p.id}',
        child: Material(
          type: MaterialType.transparency,
          child: FittedBox(child: Face(p, ring: true)),
        ),
      ),
      title: context.t(p.name),
      subtitle: Row(
        children: [
          if (late > 0) ...[
            const AppIcon('sla', size: 16, color: AppColors.redSoft),
            const SizedBox(width: 4),
            Text('$late', style: const TextStyle(color: AppColors.redSoft)),
            const SizedBox(width: 7),
          ],
          Flexible(child: Text(context.t(p.place))),
        ],
      ),
      end: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${p.score}',
            style: figure(19, color: AppColors.score(p.score)),
          ),
          const SizedBox(width: 14),
          CallBtn(
            label: context.l('Call ${p.name.en}', 'اتصال ${p.name.ar}'),
            onTap: () => callNumber(context, p.name, p.phone),
          ),
        ],
      ),
    );
  }
}

/// The chosen place next to a title; opens the choice.
class PlaceChip extends StatelessWidget {
  const PlaceChip({super.key});

  @override
  Widget build(BuildContext context) {
    final field = context.field;
    return Tap(
      key: const Key('place_chip'),
      onTap: () =>
          context.openFieldSheet<void>(AppColors.sky, const PlaceSheet()),
      child: SizedBox(
        height: 44,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  context.t(field.place?.name ?? field.me.place),
                  key: ValueKey(field.place?.id),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type(15, weight: w500, color: AppColors.skyPale),
                ),
              ),
            ),
            const SizedBox(width: 4),
            const AppIcon('down', size: 18, color: AppColors.skyPale),
          ],
        ),
      ),
    );
  }
}
