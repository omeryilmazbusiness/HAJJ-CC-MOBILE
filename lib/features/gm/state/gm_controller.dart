import 'package:material_ui/material_ui.dart';

import '../data/gm_mock_data.dart';
import '../models/gm_models.dart';

/// In-memory mock state controller for the field-leader mobile experience
/// (Sector GM by default; Region Supervisor via its own [GmScenario]).
///
/// Strictly enforces GM permissions:
/// - Read & manage tasks in GM subtree (`task.read.subtree`, `task.verify`, `task.submit_test`)
/// - Submit checklists (`checklist.submit`) & upload photo evidence (`media.upload`)
/// - Split & assign existing tasks within GM's own 14-person subtree
/// - Manage, resolve, or escalate QMS issues to GPM (`qms.issue.read.subtree`, `qms.issue.manage`)
/// - Read-only GPM announcements (cannot create or publish)
/// - Cannot create tasks, issues, users, or alter sector/camp/SLA settings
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

  GmScenario get scenario => _scenario;
  GmViewerProfile get viewer => _scenario.viewer;

  List<GmTask> get tasks => List.unmodifiable(_tasks);
  List<GmIssue> get issues => List.unmodifiable(_issues);
  List<GmTeamMember> get team => List.unmodifiable(_team);
  List<GmAnnouncement> get announcements => List.unmodifiable(_announcements);
  GmNotificationPrefs get notificationPrefs => _notificationPrefs;
  String get selectedChartRange => _selectedChartRange;

  int get unreadAnnouncementsCount =>
      _announcements.where((a) => !a.read).length;

  int get openIssuesBadgeCount =>
      _issues
          .where((i) => i.assignedToMe && !i.isResolved)
          .length;

  int get totalOpenIssuesInScope =>
      _issues.where((i) => !i.isResolved).length;

  int get totalOpenTasksCount =>
      _scenario.totalOpenTasks -
      _tasks.where((t) => t.status == GmTaskStatus.completed).length;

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

  List<GmTask> tasksForMember(String memberId) {
    return _tasks
        .where(
          (t) =>
              t.assigneeId == memberId ||
              t.splitAssignments.any((s) => s.memberIds.contains(memberId)),
        )
        .toList();
  }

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

  void toggleChecklistItem(String taskId, String itemId) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final task = _tasks[idx];
    final updated = task.checklist
        .map((c) => c.id == itemId ? c.copyWith(checked: !c.checked) : c)
        .toList();
    final checkedCount = updated.where((c) => c.checked).length;
    final computedProgress = updated.isEmpty
        ? task.progressPercent
        : ((checkedCount / updated.length) * 100).round().clamp(10, 95);
    _tasks[idx] = task.copyWith(
      checklist: updated,
      progressPercent: task.status == GmTaskStatus.completed
          ? 100
          : computedProgress,
    );
    notifyListeners();
  }

  /// Completes a task with photo evidence.
  /// Per GM rules: if approval is required, transitions to `pendingApproval`
  /// ("Pending Camp Manager / GPM approval"); otherwise marks `completed`.
  void completeTaskWithEvidence({
    required String taskId,
    required GmEvidence evidence,
  }) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return;
    final task = _tasks[idx];
    final wasOverdue = task.isOverdue;
    final nextStatus = task.requiresApproval
        ? GmTaskStatus.pendingApproval
        : GmTaskStatus.completed;
    _tasks[idx] = task.copyWith(
      status: nextStatus,
      progressPercent: 100,
      evidences: [...task.evidences, evidence],
    );
    _adjustMemberTaskCounts(
      task.assigneeId,
      openDelta: nextStatus == GmTaskStatus.completed ? -1 : 0,
      overdueDelta: wasOverdue ? -1 : 0,
    );
    notifyListeners();
  }

  /// Splits and assigns a task to selected team members in GM's subtree.
  /// Per GM rules: GM remains accountable for the overall task.
  void splitAndAssignTask({
    required String taskId,
    required List<String> memberIds,
    required String note,
  }) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1 || memberIds.isEmpty) return;
    final task = _tasks[idx];
    final assignment = GmTaskSplitAssignment(
      memberIds: List.unmodifiable(memberIds),
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    _tasks[idx] = task.copyWith(
      splitAssignments: [...task.splitAssignments, assignment],
    );
    notifyListeners();
  }

  /// Reassigns an existing task from GM's scope to a specific subtree member.
  void reassignTaskToMember({
    required String taskId,
    required String memberId,
  }) {
    final taskIdx = _tasks.indexWhere((t) => t.id == taskId);
    final member = memberById(memberId);
    if (taskIdx == -1 || member == null) return;
    final task = _tasks[taskIdx];
    final oldAssigneeId = task.assigneeId;
    if (oldAssigneeId == member.id) return;
    _tasks[taskIdx] = task.copyWith(
      assignedToMe: false,
      assigneeId: member.id,
      assigneeName: member.name,
    );
    _adjustMemberTaskCounts(
      oldAssigneeId,
      openDelta: -1,
      overdueDelta: task.isOverdue ? -1 : 0,
    );
    _adjustMemberTaskCounts(
      member.id,
      openDelta: 1,
      overdueDelta: task.isOverdue ? 1 : 0,
    );
    notifyListeners();
  }

  void _adjustMemberTaskCounts(
    String memberId, {
    int openDelta = 0,
    int overdueDelta = 0,
  }) {
    final mIdx = _team.indexWhere((m) => m.id == memberId);
    if (mIdx == -1) return;
    final m = _team[mIdx];
    _team[mIdx] = m.copyWith(
      openTasks: (m.openTasks + openDelta).clamp(0, 999),
      overdueTasks: (m.overdueTasks + overdueDelta).clamp(0, 999),
    );
  }

  /// Marks a QMS issue as resolved.
  void resolveIssue({required String issueId, String? note}) {
    final idx = _issues.indexWhere((i) => i.id == issueId);
    if (idx == -1) return;
    _issues[idx] = _issues[idx].copyWith(
      status: GmIssueStatus.resolved,
      resolutionNote: note?.trim().isEmpty ?? true ? null : note!.trim(),
    );
    notifyListeners();
  }

  /// Escalates a QMS issue to GPM with a mandatory reason.
  void escalateIssueToGpm({required String issueId, required String reason}) {
    final idx = _issues.indexWhere((i) => i.id == issueId);
    if (idx == -1 || reason.trim().isEmpty) return;
    _issues[idx] = _issues[idx].copyWith(
      status: GmIssueStatus.escalatedToGpm,
      escalationReason: reason.trim(),
    );
    notifyListeners();
  }

  void updateNotificationPrefs(GmNotificationPrefs next) {
    _notificationPrefs = next;
    notifyListeners();
  }
}
