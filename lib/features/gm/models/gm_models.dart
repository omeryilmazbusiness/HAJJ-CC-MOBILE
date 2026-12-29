import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

enum GmProgram { cahiziye, imtithal, qAndQ }

enum GmRegion { egypt, iraq, turkiye }

/// Task lifecycle, mirroring the backend (`internal/work/domain/task.go`):
/// open → in_progress → ready_to_test (photo evidence attached) → done
/// (verified by a holder of `task.verify`); cancelled at any open stage.
/// "Overdue" is not a status: it is an SLA breach flag on an open task.
enum GmTaskStatus { open, inProgress, readyToTest, done, cancelled }

/// QMS issue severity, mirroring the backend (`internal/qms/domain`).
enum GmIssueSeverity { low, normal, high, critical }

/// QMS issue lifecycle, mirroring the backend (`internal/qms/domain`):
/// open → acknowledged → in_progress → resolved → closed; open/acknowledged
/// can be rejected. Public QR reports start as pending_verification.
///
/// [inReview] is not in the backend yet: the fix was sent with a photo and
/// waits for the GPM, who completes it or sends it back.
enum GmIssueStatus {
  pendingVerification,
  open,
  acknowledged,
  inProgress,
  inReview,
  resolved,
  closed,
  rejected,
}

/// Permission keys used by the field-leader UI; the same strings as the
/// backend (`internal/shared/authz/permission.go`).
abstract final class GmPermission {
  static const taskReadSubtree = 'task.read.subtree';
  static const taskSubmitTest = 'task.submit_test';
  static const taskVerify = 'task.verify';
  static const taskAssign = 'task.assign';
  static const announcementPublish = 'announcement.publish';
  static const qmsIssueCreate = 'qms.issue.create';
  static const qmsIssueReadSubtree = 'qms.issue.read.subtree';
  static const qmsIssueManage = 'qms.issue.manage';
  static const checklistSubmit = 'checklist.submit';
  static const userProvisionChild = 'user.provision.child';
  static const mediaUpload = 'media.upload';
  static const qrManage = 'qr.manage';

  /// Shared by Sector GM, Region Supervisor and Camp Manager
  /// (`DefaultRoles` in `internal/identity/domain/role.go`).
  static const List<String> ops = [
    taskReadSubtree,
    taskSubmitTest,
    mediaUpload,
    qmsIssueCreate,
    qmsIssueReadSubtree,
    checklistSubmit,
    userProvisionChild,
  ];

  static const List<String> sectorGm = [
    ...ops,
    announcementPublish,
    taskVerify,
    qrManage,
    qmsIssueManage,
  ];

  static const List<String> regionSupervisor = [
    ...ops,
    taskVerify,
    qrManage,
    qmsIssueManage,
  ];

  /// Camp Manager in the mobile mock: the backend's default Camp Manager
  /// role holds only [ops]; this mock adds `task.verify` and
  /// `qms.issue.manage` so the manager can close Amir work and act on the
  /// camp's issues. ASSUMPTION, to be confirmed against HAJJ-CC-BE. A
  /// signed-in backend user's own permissions replace this list.
  static const List<String> campManager = [
    ...ops,
    taskVerify,
    qmsIssueManage,
  ];

  /// Amir (block leader) in the mobile mock: works their own tasks, ticks
  /// checklists and reports issues with photo evidence. The backend has no
  /// default Amir role yet. ASSUMPTION.
  static const List<String> amir = [
    taskSubmitTest,
    mediaUpload,
    qmsIssueCreate,
    checklistSubmit,
  ];
}

enum GmTeamRole { supervisor, campManager, amir }

class GmEvidence {
  const GmEvidence({
    required this.id,
    required this.capturedAt,
    required this.locationLabel,
    required this.coordinates,
    required this.source,
    this.note,
    this.imageBytes,
    this.isVideo = false,
  });

  final String id;
  final DateTime capturedAt;
  final String locationLabel;
  final String coordinates;
  final String source; // 'camera' or 'gallery'
  final String? note;
  final Uint8List? imageBytes;
  final bool isVideo;
}

class GmChecklistItem {
  const GmChecklistItem({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.checked,
  });

  final String id;
  final String title;
  final String titleAr;
  final bool checked;

  GmChecklistItem copyWith({bool? checked}) {
    return GmChecklistItem(
      id: id,
      title: title,
      titleAr: titleAr,
      checked: checked ?? this.checked,
    );
  }
}

class GmTask {
  const GmTask({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.program,
    required this.status,
    required this.progressPercent,
    required this.slaLabel,
    required this.slaLabelAr,
    required this.assignedToMe,
    required this.assigneeId,
    required this.assigneeName,
    required this.assignedByName,
    required this.verifierName,
    required this.photoRequired,
    required this.region,
    required this.campName,
    required this.areaName,
    required this.description,
    required this.descriptionAr,
    this.slaBreached = false,
    this.checklist = const [],
    this.evidences = const [],
  });

  final String id;
  final String title;
  final String titleAr;
  final GmProgram program;
  final GmTaskStatus status;
  final int progressPercent;
  final String slaLabel;
  final String slaLabelAr;
  final bool assignedToMe;
  final String assigneeId;
  final String assigneeName;
  final String assignedByName;

  /// Who verifies the task once it is ready to test (`task.verify`).
  final String verifierName;
  final bool photoRequired;

  /// The task's SLA breach time has passed while it is still open.
  final bool slaBreached;
  final GmRegion region;
  final String campName;
  final String areaName;
  final String description;
  final String descriptionAr;
  final List<GmChecklistItem> checklist;
  final List<GmEvidence> evidences;

  /// Done or cancelled.
  bool get isClosed =>
      status == GmTaskStatus.done || status == GmTaskStatus.cancelled;

  /// Open or in progress: work still to do by the assignee.
  bool get isActive =>
      status == GmTaskStatus.open || status == GmTaskStatus.inProgress;

  bool get isOverdue => slaBreached && !isClosed;

  GmTask copyWith({
    GmTaskStatus? status,
    int? progressPercent,
    bool? assignedToMe,
    bool? slaBreached,
    List<GmChecklistItem>? checklist,
    List<GmEvidence>? evidences,
  }) {
    return GmTask(
      id: id,
      title: title,
      titleAr: titleAr,
      program: program,
      status: status ?? this.status,
      progressPercent: progressPercent ?? this.progressPercent,
      slaLabel: slaLabel,
      slaLabelAr: slaLabelAr,
      assignedToMe: assignedToMe ?? this.assignedToMe,
      assigneeId: assigneeId,
      assigneeName: assigneeName,
      assignedByName: assignedByName,
      verifierName: verifierName,
      photoRequired: photoRequired,
      slaBreached: slaBreached ?? this.slaBreached,
      region: region,
      campName: campName,
      areaName: areaName,
      description: description,
      descriptionAr: descriptionAr,
      checklist: checklist ?? this.checklist,
      evidences: evidences ?? this.evidences,
    );
  }
}

/// One "Blocked" step: who could not solve the issue, and why.
class GmIssueBlock {
  const GmIssueBlock({
    required this.role,
    required this.reason,
    String? reasonAr,
    this.timeLabel,
  }) : reasonAr = reasonAr ?? reason;

  final String role;
  final String reason;
  final String reasonAr;
  final String? timeLabel;
}

/// The GPM's answer on an issue: a fix sent back for correction, or the
/// solution to an issue that was blocked at every level below.
class GmIssueReply {
  const GmIssueReply({
    required this.text,
    required this.textAr,
    required this.isSolution,
  });

  final String text;
  final String textAr;
  final bool isSolution;
}

class GmIssue {
  const GmIssue({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.severity,
    required this.status,
    required this.assignedToMe,
    required this.region,
    required this.campName,
    required this.areaName,
    required this.description,
    required this.descriptionAr,
    required this.contractorName,
    required this.contractorCompany,
    required this.contractorPhone,
    required this.reporterName,
    required this.reporterRole,
    required this.reporterPhone,
    required this.reportedAtLabel,
    required this.photoLabels,
    this.blockName,
    this.evidences = const [],
    this.escalatedTo,
    this.blocks = const [],
    this.itemCode,
    this.reply,
    this.fixEvidences = const [],
    this.resolutionNote,
  });

  final String id;
  final String title;
  final String titleAr;
  final GmIssueSeverity severity;
  final GmIssueStatus status;
  final bool assignedToMe;
  final GmRegion region;
  final String campName;
  final String areaName;
  final String description;
  final String descriptionAr;
  final String contractorName;
  final String contractorCompany;
  final String contractorPhone;
  final String reporterName;
  final String reporterRole;
  final String reporterPhone;
  final String reportedAtLabel;
  final List<String> photoLabels;

  /// The camp block the issue is in (e.g. "Block C"); a Camp Manager
  /// filters the camp's issues by block. Null when not tied to one block.
  final String? blockName;

  /// Photos attached when the issue was reported from the app.
  final List<GmEvidence> evidences;

  /// Role above the viewer that the blocked issue was sent up to ("GM",
  /// "GPM"). Mock-only: the backend has no QMS escalation action yet.
  final String? escalatedTo;

  /// Everyone who marked the issue as blocked, from the lowest role up.
  final List<GmIssueBlock> blocks;

  /// Code under the QR sticker of the item (e.g. "ARF-IRQ-C3-T114/AC-02").
  final String? itemCode;
  final GmIssueReply? reply;

  /// Photos (and a video) of the fixed state, sent for the GPM's approval.
  final List<GmEvidence> fixEvidences;
  final String? resolutionNote;

  bool get isEscalated => escalatedTo != null && !isResolved;

  bool get isInReview => status == GmIssueStatus.inReview;

  /// Blocked by the role below and now waiting for the viewer.
  bool get isBlockedBelow =>
      blocks.isNotEmpty && isActionable && reply == null;

  /// Waits for the viewer's side: not solved, not sent up, not in review.
  bool get isActionable => !isResolved && !isInReview && escalatedTo == null;

  /// Resolved, closed or rejected: nothing left to do on it.
  bool get isResolved =>
      status == GmIssueStatus.resolved ||
      status == GmIssueStatus.closed ||
      status == GmIssueStatus.rejected;

  GmIssue copyWith({
    GmIssueStatus? status,
    bool? assignedToMe,
    String? escalatedTo,
    bool clearEscalatedTo = false,
    List<GmIssueBlock>? blocks,
    bool clearReply = false,
    List<GmEvidence>? fixEvidences,
    String? resolutionNote,
  }) {
    return GmIssue(
      id: id,
      title: title,
      titleAr: titleAr,
      severity: severity,
      status: status ?? this.status,
      assignedToMe: assignedToMe ?? this.assignedToMe,
      region: region,
      campName: campName,
      areaName: areaName,
      description: description,
      descriptionAr: descriptionAr,
      contractorName: contractorName,
      contractorCompany: contractorCompany,
      contractorPhone: contractorPhone,
      reporterName: reporterName,
      reporterRole: reporterRole,
      reporterPhone: reporterPhone,
      reportedAtLabel: reportedAtLabel,
      photoLabels: photoLabels,
      blockName: blockName,
      evidences: evidences,
      escalatedTo: clearEscalatedTo ? null : escalatedTo ?? this.escalatedTo,
      blocks: blocks ?? this.blocks,
      itemCode: itemCode,
      reply: clearReply ? null : reply,
      fixEvidences: fixEvidences ?? this.fixEvidences,
      resolutionNote: resolutionNote ?? this.resolutionNote,
    );
  }
}

/// A person in the viewer's subtree. Their open/overdue task and issue
/// counts are derived from the task and issue lists (see [GmController]), so
/// cards, filters and detail pages always agree.
class GmTeamMember {
  const GmTeamMember({
    required this.id,
    required this.name,
    required this.role,
    required this.assignmentLabel,
    required this.reportsToLabel,
    required this.region,
    required this.phone,
    required this.online,
    required this.cahiziyeProgress,
    required this.imtithalProgress,
    required this.qAndQProgress,
    required this.avatarAccent,
    this.campName,
  });

  final String id;
  final String name;
  final GmTeamRole role;
  final String assignmentLabel;
  final String reportsToLabel;
  final GmRegion region;

  /// The camp a Camp Manager or Amir works in (e.g. "Camp 3"); null for a
  /// Region Supervisor, whose scope is the whole [region].
  final String? campName;
  final String phone;
  final bool online;
  final int cahiziyeProgress;
  final int imtithalProgress;
  final int qAndQProgress;
  final Color avatarAccent;

  int get starCount {
    switch (role) {
      case GmTeamRole.supervisor:
        return 2;
      case GmTeamRole.campManager:
        return 1;
      case GmTeamRole.amir:
        return 0;
    }
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class GmAnnouncement {
  const GmAnnouncement({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.body,
    required this.bodyAr,
    required this.senderName,
    required this.senderRole,
    required this.timeAgo,
    required this.timeAgoAr,
    required this.isUrgent,
    required this.read,
  });

  final String id;
  final String title;
  final String titleAr;
  final String body;
  final String bodyAr;
  final String senderName;
  final String senderRole;
  final String timeAgo;
  final String timeAgoAr;
  final bool isUrgent;
  final bool read;

  GmAnnouncement copyWith({bool? read}) {
    return GmAnnouncement(
      id: id,
      title: title,
      titleAr: titleAr,
      body: body,
      bodyAr: bodyAr,
      senderName: senderName,
      senderRole: senderRole,
      timeAgo: timeAgo,
      timeAgoAr: timeAgoAr,
      isUrgent: isUrgent,
      read: read ?? this.read,
    );
  }
}

class GmRegionCompletion {
  const GmRegionCompletion({
    required this.region,
    required this.campCount,
    required this.completionPercent,
  });

  final GmRegion region;
  final int campCount;
  final int completionPercent;
}

class GmNotificationPrefs {
  const GmNotificationPrefs({
    this.overdueTasks = true,
    this.criticalIssues = true,
    this.announcements = true,
    this.soundAndVibration = false,
  });

  final bool overdueTasks;
  final bool criticalIssues;
  final bool announcements;
  final bool soundAndVibration;

  GmNotificationPrefs copyWith({
    bool? overdueTasks,
    bool? criticalIssues,
    bool? announcements,
    bool? soundAndVibration,
  }) {
    return GmNotificationPrefs(
      overdueTasks: overdueTasks ?? this.overdueTasks,
      criticalIssues: criticalIssues ?? this.criticalIssues,
      announcements: announcements ?? this.announcements,
      soundAndVibration: soundAndVibration ?? this.soundAndVibration,
    );
  }
}

/// Which hierarchy level the signed-in field leader holds. The same mobile
/// shell serves both; screens adapt their scope (sector vs. one region).
enum GmViewerRole { sectorGm, regionSupervisor, campManager, amir }

/// The signed-in leader's own profile and scope, as shown on the Command,
/// Team and Settings screens.
class GmViewerProfile {
  const GmViewerProfile({
    required this.role,
    required this.name,
    required this.nameAr,
    required this.initials,
    required this.photo,
    required this.stars,
    required this.roleShort,
    required this.roleShortAr,
    required this.roleFull,
    required this.roleFullAr,
    required this.scopeLabel,
    required this.scopeLabelAr,
    required this.issuesScopeLabel,
    required this.issuesScopeLabelAr,
    required this.reportsToRole,
    required this.reportsToName,
    required this.reportsToPhone,
    required this.reportsToInitials,
    required this.reportsToPhoto,
    required this.aboutDescription,
    required this.aboutDescriptionAr,
    required this.permissions,
    this.singleRegion,
    this.singleCamp,
    this.blockName,
  });

  final GmViewerRole role;
  final String name;
  final String nameAr;
  final String initials;
  final String? photo;
  final int stars;
  final String roleShort;
  final String roleShortAr;
  final String roleFull;
  final String roleFullAr;

  /// e.g. "Arafat sector" / "Iraq region".
  final String scopeLabel;
  final String scopeLabelAr;

  /// e.g. "In my scope" / "In my region".
  final String issuesScopeLabel;
  final String issuesScopeLabelAr;

  /// The direct superior's role, which is also where issues escalate to.
  final String reportsToRole;
  final String reportsToName;
  final String reportsToPhone;
  final String reportsToInitials;
  final String? reportsToPhoto;
  final String aboutDescription;
  final String aboutDescriptionAr;

  /// Set when the viewer's scope is one region (Region Supervisor): issues
  /// are then filtered by camp instead of by region.
  final GmRegion? singleRegion;

  /// Set when the viewer's scope is one camp (Camp Manager, Amir): issues
  /// are then filtered by block, and the Command screen shows blocks.
  final String? singleCamp;

  /// The Amir's own block within [singleCamp] (e.g. "Block C").
  final String? blockName;

  /// Backend permission keys of the viewer's role ([GmPermission]); the UI
  /// only offers actions the backend would accept.
  final List<String> permissions;

  bool can(String permission) => permissions.contains(permission);

  bool get isSupervisor => role == GmViewerRole.regionSupervisor;
  bool get isCampManager => role == GmViewerRole.campManager;
  String get starsLabel => '★' * stars;

  /// The same profile with the permissions of a signed-in backend user.
  GmViewerProfile withPermissions(List<String> next) {
    return GmViewerProfile(
      role: role,
      name: name,
      nameAr: nameAr,
      initials: initials,
      photo: photo,
      stars: stars,
      roleShort: roleShort,
      roleShortAr: roleShortAr,
      roleFull: roleFull,
      roleFullAr: roleFullAr,
      scopeLabel: scopeLabel,
      scopeLabelAr: scopeLabelAr,
      issuesScopeLabel: issuesScopeLabel,
      issuesScopeLabelAr: issuesScopeLabelAr,
      reportsToRole: reportsToRole,
      reportsToName: reportsToName,
      reportsToPhone: reportsToPhone,
      reportsToInitials: reportsToInitials,
      reportsToPhoto: reportsToPhoto,
      aboutDescription: aboutDescription,
      aboutDescriptionAr: aboutDescriptionAr,
      permissions: List.unmodifiable(next),
      singleRegion: singleRegion,
      singleCamp: singleCamp,
      blockName: blockName,
    );
  }
}

/// A complete mock data set for one viewer: profile, KPIs and the initial
/// tasks, issues, team and announcements.
class GmScenario {
  const GmScenario({
    required this.viewer,
    required this.viewerId,
    required this.overallCompletion,
    required this.regionCompletions,
    required this.campCompletions,
    required this.rangeProgramStats,
    required this.tasks,
    required this.issues,
    required this.team,
    required this.announcements,
    this.blockCompletions = const [],
  });

  final GmViewerProfile viewer;

  /// The viewer's own id as an assignee in [tasks].
  final String viewerId;
  final int overallCompletion;
  final List<GmRegionCompletion> regionCompletions;

  /// Camp number and completion percent, per region.
  final Map<GmRegion, List<(int, int)>> campCompletions;
  final Map<String, Map<GmProgram, int>> rangeProgramStats;
  final List<GmTask> Function() tasks;
  final List<GmIssue> Function() issues;
  final List<GmTeamMember> Function() team;
  final List<GmAnnouncement> Function() announcements;

  /// Block name and completion percent within a single camp (Camp Manager).
  final List<(String, int)> blockCompletions;

  /// The same mock data, with the viewer holding [permissions] (e.g. those
  /// the backend returned for the signed-in user).
  GmScenario withPermissions(List<String> permissions) {
    return GmScenario(
      viewer: viewer.withPermissions(permissions),
      viewerId: viewerId,
      overallCompletion: overallCompletion,
      regionCompletions: regionCompletions,
      campCompletions: campCompletions,
      rangeProgramStats: rangeProgramStats,
      tasks: tasks,
      issues: issues,
      team: team,
      announcements: announcements,
      blockCompletions: blockCompletions,
    );
  }

  int get totalCamps =>
      regionCompletions.fold(0, (sum, r) => sum + r.campCount);
}
