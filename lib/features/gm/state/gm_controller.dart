import 'package:material_ui/material_ui.dart';

import '../data/gm_mock_data.dart';
import '../models/gm_models.dart';

/// In-memory mock state controller for the field-leader mobile experience
/// (Sector GM by default; Region Supervisor via its own [GmScenario]).
///
/// Only offers what the backend lets these roles do
/// (`DefaultRoles` in HAJJ-CC-BE `internal/identity/domain/role.go`):
/// - Read the subtree's tasks; submit own tasks for test with photo evidence
///   (`task.submit_test`, `media.upload`) and verify ready-to-test tasks of
///   the team (`task.verify`). Only GPM creates or assigns tasks.
/// - Tick checklists (`checklist.submit`).
/// - Acknowledge, progress and resolve QMS issues (`qms.issue.manage`), and
///   send them up to the direct superior (mock-only, no backend action yet).
/// - Publish announcements to the own scope when the role has
///   `announcement.publish` (Sector GM; not Region Supervisor).
class GmController extends ChangeNotifier {
  GmController({GmScenario scenario = GmMockData.scenario})
    : _scenario = scenario,
      _tasks = List.of(scenario.tasks()),
      _issues = List.of(scenario.issues()),
      _team = List.of(scenario.team()),
      _announcements = List.of(scenario.announcements());

  final GmScenario _scenario;

  final List<GmTask> _tasks;
  final List<GmIssue> _issues;
  final List<GmTeamMember> _team;
  final List<GmAnnouncement> _announcements;
  GmNotificationPrefs _notificationPrefs = const GmNotificationPrefs();
  String _selectedChartRange = 'all_time';
  int _publishedCount = 0;

  GmScenario get scenario => _scenario;
  GmViewerProfile get viewer => _scenario.viewer;

  List<GmTask> get tasks => List.unmodifiable(_tasks);
  List<GmIssue> get issues => List.unmodifiable(_issues);
  List<GmTeamMember> get team => List.unmodifiable(_team);
  List<GmAnnouncement> get announcements => List.unmodifiable(_announcements);
  GmNotificationPrefs get notificationPrefs => _notificationPrefs;
  String get selectedChartRange => _selectedChartRange;

  bool get canVerifyTasks => viewer.can(GmPermission.taskVerify);
  bool get canSubmitTasks => viewer.can(GmPermission.taskSubmitTest);
  bool get canManageIssues => viewer.can(GmPermission.qmsIssueManage);
  bool get canPublishAnnouncements =>
      viewer.can(GmPermission.announcementPublish);

  int get unreadAnnouncementsCount =>
      _announcements.where((a) => !a.read).length;

  int get openIssuesBadgeCount =>
      _issues.where((i) => i.assignedToMe && !i.isResolved).length;

  int get totalOpenIssuesInScope =>
      _issues.where((i) => !i.isResolved).length;

  /// Tasks in scope that are not done or cancelled.
  int get totalOpenTasksCount => _tasks.where((t) => !t.isClosed).length;

  Map<GmProgram, int> get currentProgramStats =>
      _scenario.rangeProgramStats[_selectedChartRange] ??
      _scenario.rangeProgramStats['all_time']!;

  GmTask? taskById(String id) {
    for (final t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  GmIssue? issueById(String id) {
    for (final i in _issues) {
      if (i.id == id) return i;
    }
    return null;
  }

  GmTeamMember? memberById(String id) {
    for (final m in _team) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Tasks the member is directly assigned.
  List<GmTask> tasksForMember(String memberId) =>
      _tasks.where((t) => t.assigneeId == memberId).toList();

  /// Whether [task] lies in [member]'s part of the tree: the region for a
  /// Supervisor, the camp for a Camp Manager, own tasks for an Amir.
  bool _inMemberScope(GmTeamMember member, GmTask task) {
    switch (member.role) {
      case GmTeamRole.supervisor:
        return task.region == member.region && task.assigneeId != _selfId;
      case GmTeamRole.campManager:
        return task.campName == member.campName &&
            (task.assigneeId == member.id ||
                _memberRole(task.assigneeId) == GmTeamRole.amir);
      case GmTeamRole.amir:
        return task.assigneeId == member.id;
    }
  }

  String get _selfId => _scenario.viewerId;

  GmTeamRole? _memberRole(String id) => memberById(id)?.role;

  /// Open (not done/cancelled) tasks in the member's scope, overdue first.
  List<GmTask> openTasksInScopeOf(GmTeamMember member) {
    final list = _tasks
        .where((t) => !t.isClosed && _inMemberScope(member, t))
        .toList();
    list.sort((a, b) => (b.isOverdue ? 1 : 0) - (a.isOverdue ? 1 : 0));
    return list;
  }

  int openTasksFor(GmTeamMember member) => openTasksInScopeOf(member).length;

  int overdueTasksFor(GmTeamMember member) => _tasks
      .where((t) => t.isOverdue && _inMemberScope(member, t))
      .length;

  /// Unresolved issues in the member's scope (an Amir: the ones they reported).
  int openIssuesFor(GmTeamMember member) => _issues.where((i) {
    if (i.isResolved) return false;
    switch (member.role) {
      case GmTeamRole.supervisor:
        return i.region == member.region;
      case GmTeamRole.campManager:
        return i.campName == member.campName;
      case GmTeamRole.amir:
        return i.reporterName == member.name;
    }
  }).length;

  void cycleChartRange() {
    const order = ['all_time', 'this_week', 'today'];
    final nextIdx = (order.indexOf(_selectedChartRange) + 1) % order.length;
    _selectedChartRange = order[nextIdx];
    notifyListeners();
  }

  void markAnnouncementRead(String id) {
    final i = _announcements.indexWhere((a) => a.id == id);
    if (i >= 0 && !_announcements[i].read) {
      _announcements[i] = _announcements[i].copyWith(read: true);
      notifyListeners();
    }
  }

  void markAllAnnouncementsRead() {
    for (var i = 0; i < _announcements.length; i++) {
      if (!_announcements[i].read) {
        _announcements[i] = _announcements[i].copyWith(read: true);
      }
    }
    notifyListeners();
  }

  /// Publishes an announcement to the viewer's own scope (mock). Returns
  /// false when the role lacks `announcement.publish` or the text is empty.
  bool publishAnnouncement({
    required String title,
    required String body,
    bool urgent = false,
  }) {
    if (!canPublishAnnouncements) return false;
    final t = title.trim();
    final b = body.trim();
    if (t.isEmpty || b.isEmpty) return false;
    _publishedCount++;
    _announcements.insert(
      0,
      GmAnnouncement(
        id: 'ann-own-$_publishedCount',
        title: t,
        titleAr: t,
        body: b,
        bodyAr: b,
        senderName: viewer.name,
        senderRole: viewer.roleShort,
        timeAgo: 'Just now',
        timeAgoAr: 'الآن',
        isUrgent: urgent,
        read: true,
      ),
    );
    notifyListeners();
    return true;
  }

  /// Whether the viewer may tick the task's checklist: their own open task.
  bool canEditChecklist(GmTask task) =>
      task.assignedToMe && task.isActive &&
      viewer.can(GmPermission.checklistSubmit);

  void toggleChecklistItem(String taskId, String itemId) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final task = _tasks[idx];
    if (!canEditChecklist(task)) return;
    final updated = task.checklist
        .map((c) => c.id == itemId ? c.copyWith(checked: !c.checked) : c)
        .toList();
    final checkedCount = updated.where((c) => c.checked).length;
    final computedProgress = updated.isEmpty
        ? task.progressPercent
        : ((checkedCount / updated.length) * 100).round().clamp(10, 95);
    _tasks[idx] = task.copyWith(
      checklist: updated,
      progressPercent: computedProgress,
      status: GmTaskStatus.inProgress,
    );
    notifyListeners();
  }

  /// Whether the viewer can submit the task for test: only the assignee, on
  /// an open or in-progress task (backend `SubmitForTest`).
  bool canSubmitForTest(GmTask task) =>
      canSubmitTasks && task.assignedToMe && task.isActive;

  /// Whether the viewer can verify the task: a ready-to-test task of the
  /// team (backend `Verify`, needs `task.verify`).
  bool canVerify(GmTask task) =>
      canVerifyTasks &&
      !task.assignedToMe &&
      task.status == GmTaskStatus.readyToTest;

  /// Attaches photo evidence and moves the task to ready-to-test; its
  /// verifier then marks it done.
  void submitTaskForTest({
    required String taskId,
    required GmEvidence evidence,
  }) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1 || !canSubmitForTest(_tasks[idx])) return;
    final task = _tasks[idx];
    _tasks[idx] = task.copyWith(
      status: GmTaskStatus.readyToTest,
      progressPercent: 100,
      evidences: [...task.evidences, evidence],
    );
    notifyListeners();
  }

  /// Verifies a ready-to-test task of the team and marks it done.
  void verifyTask(String taskId) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1 || !canVerify(_tasks[idx])) return;
    _tasks[idx] = _tasks[idx].copyWith(
      status: GmTaskStatus.done,
      progressPercent: 100,
      slaBreached: false,
    );
    notifyListeners();
  }

  void _setIssue(String issueId, GmIssue Function(GmIssue) change) {
    final idx = _issues.indexWhere((i) => i.id == issueId);
    if (idx == -1 || !canManageIssues) return;
    _issues[idx] = change(_issues[idx]);
    notifyListeners();
  }

  /// open → acknowledged.
  void acknowledgeIssue(String issueId) => _setIssue(
    issueId,
    (i) => i.status == GmIssueStatus.open
        ? i.copyWith(status: GmIssueStatus.acknowledged)
        : i,
  );

  /// open/acknowledged → in_progress.
  void startIssue(String issueId) => _setIssue(
    issueId,
    (i) =>
        i.status == GmIssueStatus.open ||
            i.status == GmIssueStatus.acknowledged
        ? i.copyWith(status: GmIssueStatus.inProgress)
        : i,
  );

  /// acknowledged/in_progress → resolved.
  void resolveIssue({required String issueId, String? note}) => _setIssue(
    issueId,
    (i) =>
        i.status == GmIssueStatus.acknowledged ||
            i.status == GmIssueStatus.inProgress
        ? i.copyWith(
            status: GmIssueStatus.resolved,
            resolutionNote: note?.trim().isEmpty ?? true ? null : note!.trim(),
          )
        : i,
  );

  /// Sends an issue up to the viewer's superior with a mandatory reason.
  void escalateIssue({required String issueId, required String reason}) {
    if (reason.trim().isEmpty) return;
    _setIssue(
      issueId,
      (i) => i.isResolved
          ? i
          : i.copyWith(
              escalatedTo: viewer.reportsToRole,
              escalationReason: reason.trim(),
            ),
    );
  }

  void updateNotificationPrefs(GmNotificationPrefs next) {
    _notificationPrefs = next;
    notifyListeners();
  }
}
