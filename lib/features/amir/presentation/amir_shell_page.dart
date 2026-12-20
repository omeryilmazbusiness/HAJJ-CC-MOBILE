import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_locale.dart';
import '../../gm/i18n/gm_strings.dart';
import '../../gm/models/gm_models.dart';
import '../../gm/presentation/pages/gm_command_tab.dart' show GmBar;
import '../../gm/presentation/pages/gm_issue_detail_page.dart';
import '../../gm/presentation/pages/gm_settings_tab.dart';
import '../../gm/presentation/pages/gm_task_detail_page.dart';
import '../../gm/presentation/widgets/gm_announcements_sheet.dart';
import '../../gm/presentation/widgets/gm_motion.dart';
import '../../gm/presentation/widgets/gm_scaffold_bg.dart';
import '../../gm/state/gm_controller.dart';
import '../data/amir_mock_data.dart';
import '../i18n/amir_strings.dart';
import 'amir_report_issue_page.dart';

/// Root 3-tab field screen for an Amir (block leader) on mock data: their
/// own tasks with checklists, the issues they reported (with a "Report an
/// issue" flow that needs an evidence photo), and their profile.
///
/// Simpler than the field-leader shell: an Amir leads no team, so there is
/// no Command or Team tab. Issues they report go to the Camp Manager, and
/// they can send an open report up to the Camp Manager with a reason.
class AmirShellPage extends StatefulWidget {
  const AmirShellPage({
    super.key,
    required this.localeController,
    this.controller,
    this.permissions,
    this.onSignOut,
  });

  final LocaleController localeController;

  /// Optional injected controller (tests); otherwise the shell creates one
  /// from the Amir mock data.
  final GmController? controller;

  /// Backend permissions of the signed-in user; the mock role defaults
  /// when null.
  final List<String>? permissions;
  final VoidCallback? onSignOut;

  @override
  State<AmirShellPage> createState() => _AmirShellPageState();
}

class _AmirShellPageState extends State<AmirShellPage> {
  late final bool _ownsController;
  late final GmController _controller;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    final perms = widget.permissions;
    _controller =
        widget.controller ??
        GmController(
          scenario: perms == null
              ? AmirMockData.scenario
              : AmirMockData.scenario.withPermissions(perms),
        );
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _openAnnouncements() {
    showGmAnnouncementsSheet(
      context: context,
      controller: _controller,
      localeController: widget.localeController,
    );
  }

  void _openTask(GmTask task) {
    Navigator.of(context).push(
      gmRoute<void>(
        GmTaskDetailPage(
          taskId: task.id,
          controller: _controller,
          localeController: widget.localeController,
          onOpenAnnouncements: _openAnnouncements,
          onOpenMember: (_) {},
        ),
      ),
    );
  }

  void _openIssue(GmIssue issue) {
    Navigator.of(context).push(
      gmRoute<void>(
        GmIssueDetailPage(
          issueId: issue.id,
          controller: _controller,
          localeController: widget.localeController,
          onOpenAnnouncements: _openAnnouncements,
        ),
      ),
    );
  }

  Future<void> _reportIssue() async {
    final issue = await Navigator.of(context).push<GmIssue>(
      gmRoute<GmIssue>(
        AmirReportIssuePage(
          controller: _controller,
          localeController: widget.localeController,
        ),
      ),
    );
    if (issue != null && mounted) {
      final a = AmirStrings.of(widget.localeController.locale);
      showGmToast(context, a.reportSentToast(_controller.viewer.reportsToRole));
    }
  }

  void _handleSignOut() {
    if (widget.onSignOut != null) {
      widget.onSignOut!();
      return;
    }
    final s = GmStrings.of(widget.localeController.locale);
    showGmToast(context, s.signedOutMockToast);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, widget.localeController]),
      builder: (context, _) {
        final s = GmStrings.of(widget.localeController.locale);
        final a = AmirStrings.of(widget.localeController.locale);
        final openReports = _controller.issues
            .where((i) => _controller.reportedByMe(i) && !i.isResolved)
            .length;

        return Directionality(
          textDirection: widget.localeController.textDirection,
          child: Scaffold(
            backgroundColor: GmColors.bgBottom,
            body: GmHudBackground(
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    GmTabSwitcher(
                      index: _tabIndex,
                      children: [
                        _AmirTasksTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onOpenTask: _openTask,
                        ),
                        _AmirReportsTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onOpenIssue: _openIssue,
                          onReportIssue: _reportIssue,
                        ),
                        GmSettingsTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onSignOut: _handleSignOut,
                        ),
                      ],
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: SafeArea(
                        top: false,
                        child: GmFloatingNavBar(
                          currentIndex: _tabIndex,
                          issuesBadgeCount: openReports,
                          strings: s,
                          items: [
                            (Icons.check_box_outlined, a.navMyTasks, 0),
                            (
                              Icons.campaign_outlined,
                              a.navReports,
                              openReports,
                            ),
                            (Icons.person_outline_rounded, a.navProfile, 0),
                          ],
                          onSelect: (idx) => setState(() => _tabIndex = idx),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Title row shared by the Amir tabs.
class _AmirHeader extends StatelessWidget {
  const _AmirHeader({
    required this.title,
    required this.subtitle,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
  });

  final String title;
  final String subtitle;
  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: GmColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: GmColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        GmHeaderActions(
          localeController: localeController,
          unreadAnnouncements: controller.unreadAnnouncementsCount,
          onOpenAnnouncements: onOpenAnnouncements,
        ),
      ],
    );
  }
}

class _AmirTasksTab extends StatefulWidget {
  const _AmirTasksTab({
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
  State<_AmirTasksTab> createState() => _AmirTasksTabState();
}

class _AmirTasksTabState extends State<_AmirTasksTab> {
  bool _showToDo = true;

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(widget.localeController.locale);
    final a = AmirStrings.of(widget.localeController.locale);
    final viewer = widget.controller.viewer;
    final mine = widget.controller.tasks.where((t) => t.assignedToMe).toList();
    final toDo = mine.where((t) => t.isActive).toList()
      ..sort((x, y) => (y.isOverdue ? 1 : 0) - (x.isOverdue ? 1 : 0));
    final done = mine.where((t) => !t.isActive).toList();
    final visible = _showToDo ? toDo : done;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 128),
      children: gmStagger([
        GmTopBar(
          localeController: widget.localeController,
          unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
          onOpenAnnouncements: widget.onOpenAnnouncements,
        ),
        const SizedBox(height: 10),
        _AmirHeader(
          title: a.tasksTitle,
          subtitle: a.tasksSubtitle(
            s.isAr ? viewer.scopeLabelAr : viewer.scopeLabel,
            toDo.length,
          ),
          controller: widget.controller,
          localeController: widget.localeController,
          onOpenAnnouncements: widget.onOpenAnnouncements,
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _ScopeTab(
                key: const Key('amir_tasks_todo_tab'),
                label: a.toDo(toDo.length),
                active: _showToDo,
                onTap: () => setState(() => _showToDo = true),
              ),
            ),
            Expanded(
              child: _ScopeTab(
                key: const Key('amir_tasks_submitted_tab'),
                label: a.submitted(done.length),
                active: !_showToDo,
                onTap: () => setState(() => _showToDo = false),
              ),
            ),
          ],
        ),
        const Divider(color: GmColors.divider, height: 1),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                a.noTasks,
                style: const TextStyle(fontSize: 14, color: GmColors.textMuted),
              ),
            ),
          )
        else
          for (final task in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AmirTaskCard(
                task: task,
                strings: s,
                amirStrings: a,
                onTap: () => widget.onOpenTask(task),
              ),
            ),
      ]),
    );
  }
}

class _AmirTaskCard extends StatelessWidget {
  const _AmirTaskCard({
    required this.task,
    required this.strings,
    required this.amirStrings,
    required this.onTap,
  });

  final GmTask task;
  final GmStrings strings;
  final AmirStrings amirStrings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = task.isOverdue
        ? GmColors.coral
        : GmColors.programColor(task.program);
    final checked = task.checklist.where((c) => c.checked).length;
    return GmGlassCard(
      key: Key('amir_task_${task.id}'),
      onTap: onTap,
      borderColor: task.isOverdue
          ? GmColors.coral.withValues(alpha: 0.45)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                strings.programName(task.program).toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: GmColors.programColor(task.program),
                ),
              ),
              const Spacer(),
              Text(
                task.isOverdue
                    ? amirStrings.overdue
                    : strings.taskStatusLabel(task.status),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            strings.isAr ? task.titleAr : task.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GmColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${task.areaName} · ${strings.isAr ? task.slaLabelAr : task.slaLabel}',
            style: const TextStyle(fontSize: 12.5, color: GmColors.textMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GmBar(percent: task.progressPercent, color: color),
              ),
              if (task.checklist.isNotEmpty) ...[
                const SizedBox(width: 12),
                const Icon(
                  Icons.checklist_rounded,
                  size: 16,
                  color: GmColors.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  amirStrings.checklistCount(checked, task.checklist.length),
                  style: const TextStyle(
                    fontSize: 12,
                    color: GmColors.textSecondary,
                  ),
                ),
              ],
              if (task.photoRequired) ...[
                const SizedBox(width: 10),
                const Icon(
                  Icons.photo_camera_outlined,
                  size: 16,
                  color: GmColors.textMuted,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _AmirReportsTab extends StatelessWidget {
  const _AmirReportsTab({
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onOpenIssue,
    required this.onReportIssue,
  });

  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final ValueChanged<GmIssue> onOpenIssue;
  final VoidCallback onReportIssue;

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(
      localeController.locale,
      upline: controller.viewer.reportsToRole,
    );
    final a = AmirStrings.of(localeController.locale);
    final reports = controller.issues.where(controller.reportedByMe).toList()
      ..sort((x, y) => (x.isResolved ? 1 : 0) - (y.isResolved ? 1 : 0));
    final open = reports.where((i) => !i.isResolved).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 128),
      children: gmStagger([
        GmTopBar(
          localeController: localeController,
          unreadAnnouncements: controller.unreadAnnouncementsCount,
          onOpenAnnouncements: onOpenAnnouncements,
        ),
        const SizedBox(height: 10),
        _AmirHeader(
          title: a.reportsTitle,
          subtitle: a.reportsSubtitle(open),
          controller: controller,
          localeController: localeController,
          onOpenAnnouncements: onOpenAnnouncements,
        ),
        const SizedBox(height: 18),
        if (controller.canReportIssues) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('amir_report_issue_button'),
              onPressed: onReportIssue,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(
                a.reportIssue,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: GmColors.amber,
                foregroundColor: const Color(0xFF1A1000),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
        if (reports.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                a.noReports,
                style: const TextStyle(fontSize: 14, color: GmColors.textMuted),
              ),
            ),
          )
        else
          for (final issue in reports)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AmirReportCard(
                issue: issue,
                strings: s,
                amirStrings: a,
                onTap: () => onOpenIssue(issue),
              ),
            ),
      ]),
    );
  }
}

class _AmirReportCard extends StatelessWidget {
  const _AmirReportCard({
    required this.issue,
    required this.strings,
    required this.amirStrings,
    required this.onTap,
  });

  final GmIssue issue;
  final GmStrings strings;
  final AmirStrings amirStrings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = issue.isResolved
        ? GmColors.emerald
        : issue.isEscalated
        ? GmColors.purple
        : GmColors.severityColor(issue.severity);
    final status = issue.isEscalated
        ? amirStrings.sentTo(issue.escalatedTo!)
        : strings.issueStatusLabel(issue.status);
    return GmGlassCard(
      key: Key('amir_report_${issue.id}'),
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            issue.isResolved
                ? Icons.check_circle_outline_rounded
                : Icons.warning_amber_rounded,
            color: color,
            size: 28,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.isAr ? issue.titleAr : issue.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: GmColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${strings.severityLabel(issue.severity)} · ${issue.areaName}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: GmColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$status · ${issue.reportedAtLabel}',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: GmColors.textMuted),
        ],
      ),
    );
  }
}

class _ScopeTab extends StatelessWidget {
  const _ScopeTab({
    super.key,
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
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? GmColors.sky : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? GmColors.textPrimary : GmColors.textMuted,
          ),
        ),
      ),
    );
  }
}
