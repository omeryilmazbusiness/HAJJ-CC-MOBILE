import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';

enum _TaskFilter { all, active, blocked, overdue, rtt }

class GmTasksTab extends StatefulWidget {
  const GmTasksTab({
    super.key,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onOpenTask,
  });

  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final ValueChanged<GmTask> onOpenTask;

  @override
  State<GmTasksTab> createState() => _GmTasksTabState();
}

class _GmTasksTabState extends State<GmTasksTab> {
  bool _assignedToMeOnly = true;
  _TaskFilter _statusFilter = _TaskFilter.all;
  GmProgram? _programFilter;

  List<GmTask> get _scopeTasks {
    return widget.controller.tasks
        .where((t) => _assignedToMeOnly ? t.assignedToMe : !t.assignedToMe)
        .toList();
  }

  List<GmTask> get _filteredTasks {
    return _scopeTasks.where((t) {
      if (_programFilter != null && t.program != _programFilter) return false;
      switch (_statusFilter) {
        case _TaskFilter.all:
          return true;
        case _TaskFilter.active:
          return t.status == GmTaskStatus.active ||
              t.status == GmTaskStatus.pendingApproval;
        case _TaskFilter.blocked:
          return t.status == GmTaskStatus.blocked;
        case _TaskFilter.overdue:
          return t.status == GmTaskStatus.overdue;
        case _TaskFilter.rtt:
          return t.status == GmTaskStatus.rtt;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(widget.localeController.locale);
    final myTasksCount =
        widget.controller.tasks.where((t) => t.assignedToMe).length;
    final teamTasksCount =
        widget.controller.tasks.where((t) => !t.assignedToMe).length;

    final scope = _scopeTasks;
    final countAll = scope.length;
    final countActive = scope
        .where(
          (t) =>
              t.status == GmTaskStatus.active ||
              t.status == GmTaskStatus.pendingApproval,
        )
        .length;
    final countBlocked =
        scope.where((t) => t.status == GmTaskStatus.blocked).length;
    final countOverdue =
        scope.where((t) => t.status == GmTaskStatus.overdue).length;
    final countRtt = scope.where((t) => t.status == GmTaskStatus.rtt).length;

    final visibleTasks = _filteredTasks;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 128),
      children: gmStagger([
        GmTopBar(
          localeController: widget.localeController,
          unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
          onOpenAnnouncements: widget.onOpenAnnouncements,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.tasksTitle,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: GmColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.tasksSubtitle(
                      s.isAr
                          ? widget.controller.viewer.scopeLabelAr
                          : widget.controller.viewer.scopeLabel,
                      widget.controller.totalOpenTasksCount,
                    ),
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: GmColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.zero,
              child: GmHeaderActions(
                localeController: widget.localeController,
                unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
                onOpenAnnouncements: widget.onOpenAnnouncements,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 5-column KPI status filter bar
        GmGlassCard(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          borderRadius: 18,
          child: Row(
            children: [
              _KpiCell(
                icon: Icons.format_list_bulleted_rounded,
                count: countAll,
                label: s.filterAll,
                color: GmColors.textPrimary,
                active: _statusFilter == _TaskFilter.all,
                onTap: () => setState(() => _statusFilter = _TaskFilter.all),
              ),
              _KpiDivider(),
              _KpiCell(
                icon: Icons.check_box_outlined,
                count: countActive,
                label: s.filterActive,
                color: GmColors.sky,
                active: _statusFilter == _TaskFilter.active,
                onTap: () => setState(() => _statusFilter = _TaskFilter.active),
              ),
              _KpiDivider(),
              _KpiCell(
                icon: Icons.warning_amber_rounded,
                count: countBlocked,
                label: s.filterBlocked,
                color: GmColors.amber,
                active: _statusFilter == _TaskFilter.blocked,
                onTap: () =>
                    setState(() => _statusFilter = _TaskFilter.blocked),
              ),
              _KpiDivider(),
              _KpiCell(
                icon: Icons.access_time_rounded,
                count: countOverdue,
                label: s.filterOverdue,
                color: GmColors.coral,
                active: _statusFilter == _TaskFilter.overdue,
                onTap: () =>
                    setState(() => _statusFilter = _TaskFilter.overdue),
              ),
              _KpiDivider(),
              _KpiCell(
                icon: Icons.verified_user_outlined,
                count: countRtt,
                label: s.filterRtt,
                color: GmColors.purple,
                active: _statusFilter == _TaskFilter.rtt,
                onTap: () => setState(() => _statusFilter = _TaskFilter.rtt),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Scope tabs: Assigned to me / My team
        Row(
          children: [
            Expanded(
              child: _ScopeTab(
                label: s.assignedToMe(myTasksCount),
                active: _assignedToMeOnly,
                onTap: () => setState(() => _assignedToMeOnly = true),
              ),
            ),
            Expanded(
              child: _ScopeTab(
                label: s.myTeamScope(teamTasksCount),
                active: !_assignedToMeOnly,
                onTap: () => setState(() => _assignedToMeOnly = false),
              ),
            ),
          ],
        ),
        const Divider(color: GmColors.divider, height: 1),
        const SizedBox(height: 14),

        // Program filter row: Imtithal / Q&Q / Cahiziye
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ProgramFilterChip(
              label: s.programName(GmProgram.imtithal),
              color: GmColors.sky,
              selected: _programFilter == GmProgram.imtithal,
              onTap: () => setState(
                () => _programFilter = _programFilter == GmProgram.imtithal
                    ? null
                    : GmProgram.imtithal,
              ),
            ),
            _ProgramFilterChip(
              label: s.programName(GmProgram.qAndQ),
              color: GmColors.amber,
              selected: _programFilter == GmProgram.qAndQ,
              onTap: () => setState(
                () => _programFilter = _programFilter == GmProgram.qAndQ
                    ? null
                    : GmProgram.qAndQ,
              ),
            ),
            _ProgramFilterChip(
              label: s.programName(GmProgram.cahiziye),
              color: GmColors.emerald,
              selected: _programFilter == GmProgram.cahiziye,
              onTap: () => setState(
                () => _programFilter = _programFilter == GmProgram.cahiziye
                    ? null
                    : GmProgram.cahiziye,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (visibleTasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                s.noTasksMatch,
                style: const TextStyle(
                  fontSize: 14,
                  color: GmColors.textMuted,
                ),
              ),
            ),
          )
        else
          ...visibleTasks.map(
            (task) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TaskCard(
                task: task,
                strings: s,
                onTap: () => widget.onOpenTask(task),
              ),
            ),
          ),
      ]),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.strings,
    required this.onTap,
  });

  final GmTask task;
  final GmStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final programColor = GmColors.programColor(task.program);
    final isOverdue = task.isOverdue;
    final isPendingApproval = task.status == GmTaskStatus.pendingApproval;
    final isCompleted = task.status == GmTaskStatus.completed;

    return GmGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
      
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            GmColors.programIcon(task.program),
            color: programColor,
            size: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      strings.programName(task.program).toUpperCase(),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: programColor,
                      ),
                    ),
                    if (isOverdue)
                      Text(
                        strings.overdueTaskBadge,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: GmColors.coral,
                        ),
                      ),
                    if (isPendingApproval)
                      Text(
                        strings.pendingApprovalStatus,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: GmColors.purple,
                        ),
                      ),
                    if (isCompleted)
                      Text(
                        strings.completedStatus.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: GmColors.emerald,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  strings.isAr ? task.titleAr : task.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: GmColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: isOverdue ? GmColors.coral : GmColors.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        strings.isAr ? task.slaLabelAr : task.slaLabel,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isOverdue
                              ? GmColors.coral
                              : GmColors.textMuted,
                          fontWeight:
                              isOverdue ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (!task.assignedToMe) ...[
                      const SizedBox(width: 8),
                      Text(
                        '· ${task.assigneeName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: GmColors.textDim,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${task.progressPercent}%',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: programColor,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: GmColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _KpiCell extends StatelessWidget {
  const _KpiCell({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final String label;
  final Color color;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: active ? GmColors.textPrimary : GmColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? color : GmColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 2.5,
              width: active ? 42 : 0,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 52,
      color: GmColors.divider,
    );
  }
}

class _ScopeTab extends StatelessWidget {
  const _ScopeTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? GmColors.sky : GmColors.textMuted,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 2.5,
            width: active ? 92 : 0,
            decoration: BoxDecoration(
              color: GmColors.sky,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgramFilterChip extends StatelessWidget {
  const _ProgramFilterChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? color.withValues(alpha: 0.16) : Colors.transparent,
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.55) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.65),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? GmColors.textPrimary : GmColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
