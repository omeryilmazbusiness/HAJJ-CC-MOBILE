import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

enum GmProgram { cahiziye, imtithal, qAndQ }

enum GmRegion { egypt, iraq, turkiye }

enum GmTaskStatus { active, blocked, overdue, rtt, pendingApproval, completed }

enum GmIssueSeverity { critical, major, minor }

enum GmIssueStatus {
  open,
  investigating,
  awaitingContractor,
  escalatedToGpm,
  resolved,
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
  });

  final String id;
  final DateTime capturedAt;
  final String locationLabel;
  final String coordinates;
  final String source; // 'camera' or 'gallery'
  final String? note;
  final Uint8List? imageBytes;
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

class GmTaskSplitAssignment {
  const GmTaskSplitAssignment({
    required this.memberIds,
    required this.note,
    required this.createdAt,
  });

  final List<String> memberIds;
  final String note;
  final DateTime createdAt;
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
    required this.approverName,
    required this.requiresApproval,
    required this.photoRequired,
    required this.region,
    required this.campName,
    required this.areaName,
    required this.description,
    required this.descriptionAr,
    this.checklist = const [],
    this.evidences = const [],
    this.splitAssignments = const [],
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
  final String approverName;
  final bool requiresApproval;
  final bool photoRequired;
  final GmRegion region;
  final String campName;
  final String areaName;
  final String description;
  final String descriptionAr;
  final List<GmChecklistItem> checklist;
  final List<GmEvidence> evidences;
  final List<GmTaskSplitAssignment> splitAssignments;

  bool get isOverdue => status == GmTaskStatus.overdue;

  GmTask copyWith({
    GmTaskStatus? status,
    int? progressPercent,
    bool? assignedToMe,
    String? assigneeId,
    String? assigneeName,
    List<GmChecklistItem>? checklist,
    List<GmEvidence>? evidences,
    List<GmTaskSplitAssignment>? splitAssignments,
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
      assigneeId: assigneeId ?? this.assigneeId,
      assigneeName: assigneeName ?? this.assigneeName,
      assignedByName: assignedByName,
      approverName: approverName,
      requiresApproval: requiresApproval,
      photoRequired: photoRequired,
      region: region,
      campName: campName,
      areaName: areaName,
      description: description,
      descriptionAr: descriptionAr,
      checklist: checklist ?? this.checklist,
      evidences: evidences ?? this.evidences,
      splitAssignments: splitAssignments ?? this.splitAssignments,
    );
  }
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
    this.escalationReason,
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
  final String? escalationReason;
  final String? resolutionNote;

  bool get isEscalated => status == GmIssueStatus.escalatedToGpm;
  bool get isResolved => status == GmIssueStatus.resolved;

  GmIssue copyWith({
    GmIssueStatus? status,
    String? escalationReason,
    String? resolutionNote,
  }) {
    return GmIssue(
      id: id,
      title: title,
      titleAr: titleAr,
      severity: severity,
      status: status ?? this.status,
      assignedToMe: assignedToMe,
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
      escalationReason: escalationReason ?? this.escalationReason,
      resolutionNote: resolutionNote ?? this.resolutionNote,
    );
  }
}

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
    required this.openTasks,
    required this.overdueTasks,
    required this.issuesCount,
    required this.cahiziyeProgress,
    required this.imtithalProgress,
    required this.qAndQProgress,
    required this.avatarAccent,
  });

  final String id;
  final String name;
  final GmTeamRole role;
  final String assignmentLabel;
  final String reportsToLabel;
  final GmRegion region;
  final String phone;
  final bool online;
  final int openTasks;
  final int overdueTasks;
  final int issuesCount;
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

  GmTeamMember copyWith({
    int? openTasks,
    int? overdueTasks,
    int? issuesCount,
  }) {
    return GmTeamMember(
      id: id,
      name: name,
      role: role,
      assignmentLabel: assignmentLabel,
      reportsToLabel: reportsToLabel,
      region: region,
      phone: phone,
      online: online,
      openTasks: openTasks ?? this.openTasks,
      overdueTasks: overdueTasks ?? this.overdueTasks,
      issuesCount: issuesCount ?? this.issuesCount,
      cahiziyeProgress: cahiziyeProgress,
      imtithalProgress: imtithalProgress,
      qAndQProgress: qAndQProgress,
      avatarAccent: avatarAccent,
    );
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
enum GmViewerRole { sectorGm, regionSupervisor }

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
    this.singleRegion,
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

  bool get isSupervisor => role == GmViewerRole.regionSupervisor;
  String get starsLabel => '★' * stars;
}

/// A complete mock data set for one viewer: profile, KPIs and the initial
/// tasks, issues, team and announcements.
class GmScenario {
  const GmScenario({
    required this.viewer,
    required this.totalOpenTasks,
    required this.overallCompletion,
    required this.regionCompletions,
    required this.campCompletions,
    required this.rangeProgramStats,
    required this.tasks,
    required this.issues,
    required this.team,
    required this.announcements,
  });

  final GmViewerProfile viewer;
  final int totalOpenTasks;
  final int overallCompletion;
  final List<GmRegionCompletion> regionCompletions;

  /// Camp number and completion percent, per region.
  final Map<GmRegion, List<(int, int)>> campCompletions;
  final Map<String, Map<GmProgram, int>> rangeProgramStats;
  final List<GmTask> Function() tasks;
  final List<GmIssue> Function() issues;
  final List<GmTeamMember> Function() team;
  final List<GmAnnouncement> Function() announcements;

  int get totalCamps =>
      regionCompletions.fold(0, (sum, r) => sum + r.campCount);
}
