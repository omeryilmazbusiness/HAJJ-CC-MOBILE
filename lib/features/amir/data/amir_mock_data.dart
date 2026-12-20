import '../../camp_manager/data/camp_manager_mock_data.dart';
import '../../gm/models/gm_models.dart';
import '../../supervisor/data/supervisor_mock_data.dart';

/// Offline mock data for the Amir (block leader) field screen: Khaled
/// Nasser, Amir of Block C in Camp 3 (Iraq), who reports to the Camp
/// Manager.
///
/// Built from the Camp Manager's data so both screens show the same tasks
/// and issues: the Amir's tasks are the Camp Manager's team tasks assigned
/// to them, and their reports are the camp issues they raised.
///
/// ASSUMPTION: the backend gives Amirs no task permissions yet; this mock
/// lets them work their own tasks (see [GmPermission.amir]).
class AmirMockData {
  const AmirMockData._();

  static const String selfId = CampManagerMockData.amirCId;
  static const String amirName = CampManagerMockData.amirCName;
  static const String blockName = 'Block C';

  static const GmViewerProfile viewer = GmViewerProfile(
    role: GmViewerRole.amir,
    name: amirName,
    nameAr: 'خالد ناصر',
    initials: 'KN',
    photo: 'assets/images/avatars/f4bb5.jpg',
    stars: 0,
    roleShort: 'Amir · Camp 3 · Block C',
    roleShortAr: 'أمير · المخيم 3 · المجمع C',
    roleFull: 'Amir · Camp 3 · Block C · Iraq',
    roleFullAr: 'أمير · المخيم 3 · المجمع C · العراق',
    scopeLabel: 'Camp 3 · Block C',
    scopeLabelAr: 'المخيم 3 · المجمع C',
    issuesScopeLabel: 'My reports',
    issuesScopeLabelAr: 'بلاغاتي',
    reportsToRole: 'Camp Manager',
    reportsToName: CampManagerMockData.managerName,
    reportsToPhone: '+966 55 220 3302',
    reportsToInitials: 'IK',
    reportsToPhoto: 'assets/images/avatars/d6c9d.jpg',
    aboutDescription: 'Amir (Camp 3 · Block C) Field Screen — Mock Data Mode.',
    aboutDescriptionAr: 'الشاشة الميدانية للأمير (المخيم 3 · المجمع C) — وضع البيانات التجريبية.',
    singleRegion: GmRegion.iraq,
    singleCamp: CampManagerMockData.campName,
    blockName: blockName,
    permissions: GmPermission.amir,
  );

  static const GmScenario scenario = GmScenario(
    viewer: viewer,
    viewerId: selfId,
    overallCompletion: 72,
    regionCompletions: [
      GmRegionCompletion(
        region: GmRegion.iraq,
        campCount: 1,
        completionPercent: 69,
      ),
    ],
    campCompletions: {
      GmRegion.iraq: [(3, 69)],
    },
    blockCompletions: [(blockName, 72)],
    rangeProgramStats: {
      'all_time': {
        GmProgram.imtithal: 84,
        GmProgram.cahiziye: 70,
        GmProgram.qAndQ: 74,
      },
    },
    tasks: initialTasks,
    issues: initialIssues,
    team: initialTeam,
    announcements: SupervisorMockData.initialAnnouncements,
  );

  /// The Camp Manager's team tasks assigned to this Amir.
  static List<GmTask> initialTasks() => [
    for (final t in CampManagerMockData.initialTasks())
      if (t.assigneeId == selfId) t.copyWith(assignedToMe: true),
  ];

  /// The camp issues this Amir reported.
  static List<GmIssue> initialIssues() => [
    for (final i in CampManagerMockData.initialIssues())
      if (i.reporterName == amirName) i.copyWith(assignedToMe: false),
  ];

  /// An Amir leads no one in the app.
  static List<GmTeamMember> initialTeam() => const [];
}
