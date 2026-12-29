import 'package:material_ui/material_ui.dart';

import '../../gm/data/gm_mock_data.dart';
import '../../gm/models/gm_models.dart';
import '../../supervisor/data/supervisor_mock_data.dart';

/// Offline mock data for the Camp Manager (Camp 3, Iraq) mobile experience.
///
/// The Camp Manager uses the same field-leader shell as the Sector GM and the
/// Region Supervisor, scoped to one camp: blocks instead of camps, the
/// camp's Amirs as the team, and issues escalated to the Region Supervisor.
///
/// ASSUMPTIONS (mock only, nothing is sent to the backend):
/// - Camp 3 has four blocks (A–D), each led by one Amir.
/// - Amirs hold their own tasks here; the backend gives Amirs no task
///   permissions yet (see [GmPermission.amir]).
/// - The Camp Manager verifies Amir tasks and manages the camp's issues
///   (see [GmPermission.campManager]).
class CampManagerMockData {
  const CampManagerMockData._();

  static const String managerName = 'Ibrahim Kaya';

  /// The Camp Manager's id, the same as in the Region Supervisor's team.
  static const String selfId = 'sv-cm-3';
  static const String campName = 'Camp 3';

  /// The Amir of Block C, who has their own demo account
  /// (see `AmirMockData`).
  static const String amirCId = 'sv-am-3c';
  static const String amirCName = 'Khaled Nasser';

  static const String _me = '$managerName (Camp Manager)';
  static const String _gpm = '${GmMockData.gpmName} (GPM)';
  static const String _supervisor =
      '${SupervisorMockData.supervisorName} (Supervisor)';
  static const String _reportsToMe = 'Ibrahim Kaya · Camp Manager, Camp 3';

  static const GmViewerProfile viewer = GmViewerProfile(
    role: GmViewerRole.campManager,
    name: managerName,
    nameAr: 'إبراهيم كايا',
    initials: 'IK',
    photo: 'assets/images/avatars/d6c9d.jpg',
    stars: 1,
    roleShort: 'Camp Manager · Camp 3',
    roleShortAr: 'مدير المخيم · المخيم 3',
    roleFull: 'Camp Manager · Camp 3 · Iraq',
    roleFullAr: 'مدير المخيم · المخيم 3 · العراق',
    scopeLabel: 'Camp 3',
    scopeLabelAr: 'المخيم 3',
    issuesScopeLabel: 'In my camp',
    issuesScopeLabelAr: 'ضمن مخيمي',
    reportsToRole: 'Supervisor',
    reportsToName: SupervisorMockData.supervisorName,
    reportsToPhone: '+966 12 555 0102',
    reportsToInitials: 'OK',
    reportsToPhoto: 'assets/images/avatars/2f2b1.jpg',
    aboutDescription:
        'Camp Manager (Camp 3) Mobile Operations Console — Mock Data Mode.',
    aboutDescriptionAr:
        'وحدة عمليات مدير المخيم (المخيم 3) للجوال — وضع البيانات التجريبية.',
    singleRegion: GmRegion.iraq,
    singleCamp: campName,
    permissions: GmPermission.campManager,
  );

  static const GmScenario scenario = GmScenario(
    viewer: viewer,
    viewerId: selfId,
    overallCompletion: 69,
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
    blockCompletions: [
      ('Block A', 76),
      ('Block B', 58),
      ('Block C', 72),
      ('Block D', 67),
    ],
    rangeProgramStats: {
      'all_time': {
        GmProgram.imtithal: 88,
        GmProgram.cahiziye: 64,
        GmProgram.qAndQ: 71,
      },
      'this_week': {
        GmProgram.imtithal: 84,
        GmProgram.cahiziye: 61,
        GmProgram.qAndQ: 69,
      },
      'today': {
        GmProgram.imtithal: 90,
        GmProgram.cahiziye: 70,
        GmProgram.qAndQ: 74,
      },
    },
    tasks: initialTasks,
    issues: initialIssues,
    team: initialTeam,
    announcements: SupervisorMockData.initialAnnouncements,
  );

  static List<GmTeamMember> initialTeam() {
    return const [
      GmTeamMember(
        id: 'cm3-am-a',
        name: 'Yusuf Demir',
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 3 · Block A',
        campName: campName,
        reportsToLabel: _reportsToMe,
        region: GmRegion.iraq,
        phone: '+966 12 555 0105',
        online: true,
        cahiziyeProgress: 72,
        imtithalProgress: 90,
        qAndQProgress: 76,
        avatarAccent: Color(0xFF34D399),
      ),
      GmTeamMember(
        id: 'cm3-am-b',
        name: 'Tariq Al-Amin',
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 3 · Block B',
        campName: campName,
        reportsToLabel: _reportsToMe,
        region: GmRegion.iraq,
        phone: '+966 12 555 0106',
        online: false,
        cahiziyeProgress: 51,
        imtithalProgress: 82,
        qAndQProgress: 66,
        avatarAccent: Color(0xFF38BDF8),
      ),
      GmTeamMember(
        id: amirCId,
        name: amirCName,
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 3 · Block C',
        campName: campName,
        reportsToLabel: _reportsToMe,
        region: GmRegion.iraq,
        phone: '+966 12 555 0103',
        online: true,
        cahiziyeProgress: 70,
        imtithalProgress: 84,
        qAndQProgress: 74,
        avatarAccent: Color(0xFF34D399),
      ),
      GmTeamMember(
        id: 'cm3-am-d',
        name: 'Bilal Haddad',
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 3 · Block D',
        campName: campName,
        reportsToLabel: _reportsToMe,
        region: GmRegion.iraq,
        phone: '+966 12 555 0107',
        online: true,
        cahiziyeProgress: 63,
        imtithalProgress: 86,
        qAndQProgress: 70,
        avatarAccent: Color(0xFF34D399),
      ),
    ];
  }

  static GmTask _task({
    required String id,
    required String title,
    required String titleAr,
    required GmProgram program,
    required GmTaskStatus status,
    required int progress,
    required String sla,
    required String slaAr,
    required String assigneeId,
    required String assigneeName,
    required String area,
    required String description,
    required String descriptionAr,
    bool assignedToMe = false,
    bool slaBreached = false,
    String verifier = _me,
    bool photoRequired = true,
    List<GmChecklistItem> checklist = const [],
  }) {
    return GmTask(
      id: id,
      title: title,
      titleAr: titleAr,
      program: program,
      status: status,
      progressPercent: progress,
      slaLabel: sla,
      slaLabelAr: slaAr,
      assignedToMe: assignedToMe,
      assigneeId: assigneeId,
      assigneeName: assigneeName,
      assignedByName: _gpm,
      verifierName: verifier,
      slaBreached: slaBreached,
      photoRequired: photoRequired,
      region: GmRegion.iraq,
      campName: campName,
      areaName: area,
      description: description,
      descriptionAr: descriptionAr,
      checklist: checklist,
    );
  }

  static List<GmTask> initialTasks() {
    return [
      // === ASSIGNED TO ME (3): the Supervisor verifies them ===
      _task(
        id: 'cm-task-m1',
        title: 'Power inspection · Tent block B-09',
        titleAr: 'فحص الكهرباء · مجمع الخيام B-09',
        program: GmProgram.cahiziye,
        status: GmTaskStatus.inProgress,
        slaBreached: true,
        progress: 64,
        sla: '2h 10m overdue',
        slaAr: 'متأخر 2 س و 10 د',
        assignedToMe: true,
        assigneeId: selfId,
        assigneeName: managerName,
        verifier: _supervisor,
        area: 'Tent block B-09',
        description: 'Inspect distribution boards and RCD trip tests for every tent in block B-09.',
        descriptionAr:
            'فحص لوحات التوزيع واختبار قواطع التسرب لكل خيمة في المجمع B-09.',
        checklist: const [
          GmChecklistItem(
            id: 'pi-1',
            title: 'Distribution boards B-01 to B-05',
            titleAr: 'لوحات التوزيع B-01 إلى B-05',
            checked: true,
          ),
          GmChecklistItem(
            id: 'pi-2',
            title: 'Distribution boards B-06 to B-09',
            titleAr: 'لوحات التوزيع B-06 إلى B-09',
            checked: false,
          ),
          GmChecklistItem(
            id: 'pi-3',
            title: 'RCD trip test logged',
            titleAr: 'تسجيل اختبار قواطع التسرب',
            checked: false,
          ),
        ],
      ),
      _task(
        id: 'cm-task-m2',
        title: 'Tent ventilation check · block C',
        titleAr: 'فحص تهوية الخيام · المجمع C',
        program: GmProgram.cahiziye,
        status: GmTaskStatus.inProgress,
        progress: 40,
        sla: 'Due in 3h',
        slaAr: 'متبقي 3 ساعات',
        assignedToMe: true,
        assigneeId: selfId,
        assigneeName: managerName,
        verifier: _supervisor,
        area: 'Block C',
        description: 'Verify extractor fans and air flow in all block C tents before the afternoon heat peak.',
        descriptionAr: 'التحقق من مراوح الشفط وتدفق الهواء في جميع خيام المجمع C قبل ذروة الحر.',
      ),
      _task(
        id: 'cm-task-m3',
        title: 'Daily camp readiness sign-off',
        titleAr: 'اعتماد الجاهزية اليومية للمخيم',
        program: GmProgram.imtithal,
        status: GmTaskStatus.open,
        progress: 0,
        sla: 'Due in 6h',
        slaAr: 'متبقي 6 ساعات',
        assignedToMe: true,
        assigneeId: selfId,
        assigneeName: managerName,
        verifier: _supervisor,
        area: 'Blocks A–D',
        description: 'Collect the four block readiness checklists from the Amirs and sign off the camp.',
        descriptionAr:
            'جمع قوائم جاهزية المجمعات الأربعة من الأمراء واعتماد المخيم.',
        checklist: const [
          GmChecklistItem(
            id: 'dr-1',
            title: 'Block A and B checklists received',
            titleAr: 'استلام قوائم المجمعين A و B',
            checked: false,
          ),
          GmChecklistItem(
            id: 'dr-2',
            title: 'Block C and D checklists received',
            titleAr: 'استلام قوائم المجمعين C و D',
            checked: false,
          ),
        ],
      ),

      // === MY TEAM (5, on the block Amirs): I verify them ===
      _task(
        id: 'cm-task-t1',
        title: 'Block C morning tent round',
        titleAr: 'الجولة الصباحية على خيام المجمع C',
        program: GmProgram.qAndQ,
        status: GmTaskStatus.inProgress,
        progress: 34,
        sla: 'Due in 2h',
        slaAr: 'متبقي ساعتان',
        assigneeId: amirCId,
        assigneeName: amirCName,
        area: 'Block C',
        description: 'Walk every tent in block C and check bedding, cooling and cleanliness.',
        descriptionAr:
            'المرور على جميع خيام المجمع C والتحقق من الفرش والتبريد والنظافة.',
        checklist: const [
          GmChecklistItem(
            id: 'cr-1',
            title: 'Tents C-01 to C-08 checked',
            titleAr: 'فحص الخيام C-01 إلى C-08',
            checked: true,
          ),
          GmChecklistItem(
            id: 'cr-2',
            title: 'Tents C-09 to C-16 checked',
            titleAr: 'فحص الخيام C-09 إلى C-16',
            checked: false,
          ),
          GmChecklistItem(
            id: 'cr-3',
            title: 'AC units running in all tents',
            titleAr: 'تشغيل وحدات التكييف في جميع الخيام',
            checked: false,
          ),
        ],
      ),
      _task(
        id: 'cm-task-t2',
        title: 'Block C fire extinguisher check',
        titleAr: 'فحص طفايات الحريق في المجمع C',
        program: GmProgram.imtithal,
        status: GmTaskStatus.open,
        slaBreached: true,
        progress: 0,
        sla: '40m overdue',
        slaAr: 'متأخر 40 د',
        assigneeId: amirCId,
        assigneeName: amirCName,
        area: 'Block C',
        description: 'Check the pressure gauge and seal of the six extinguishers in block C.',
        descriptionAr: 'فحص عداد الضغط والختم لطفايات الحريق الست في المجمع C.',
        checklist: const [
          GmChecklistItem(
            id: 'fe-1',
            title: 'Gauges in the green zone',
            titleAr: 'العدادات في المنطقة الخضراء',
            checked: false,
          ),
          GmChecklistItem(
            id: 'fe-2',
            title: 'Seals and tags intact',
            titleAr: 'الأختام والبطاقات سليمة',
            checked: false,
          ),
        ],
      ),
      _task(
        id: 'cm-task-t3',
        title: 'Block C water point cleaning',
        titleAr: 'تنظيف نقاط المياه في المجمع C',
        program: GmProgram.qAndQ,
        status: GmTaskStatus.readyToTest,
        progress: 100,
        sla: 'Ready to test',
        slaAr: 'جاهز للاختبار',
        assigneeId: amirCId,
        assigneeName: amirCName,
        area: 'Block C',
        description: 'Clean and photograph the two drinking water points.',
        descriptionAr: 'تنظيف وتصوير نقطتي مياه الشرب.',
      ),
      _task(
        id: 'cm-task-t4',
        title: 'Block A walkway shade check',
        titleAr: 'فحص مظلات ممر المجمع A',
        program: GmProgram.cahiziye,
        status: GmTaskStatus.readyToTest,
        progress: 100,
        sla: 'Ready to test',
        slaAr: 'جاهز للاختبار',
        assigneeId: 'cm3-am-a',
        assigneeName: 'Yusuf Demir',
        area: 'Block A walkway',
        description: 'Check every shade canopy panel on the block A walkway.',
        descriptionAr: 'فحص جميع ألواح المظلات على ممر المجمع A.',
      ),
      _task(
        id: 'cm-task-t5',
        title: 'Block B headcount',
        titleAr: 'تعداد الحجاج في المجمع B',
        program: GmProgram.qAndQ,
        status: GmTaskStatus.inProgress,
        slaBreached: true,
        progress: 50,
        sla: '1h 15m overdue',
        slaAr: 'متأخر 1 س و 15 د',
        assigneeId: 'cm3-am-b',
        assigneeName: 'Tariq Al-Amin',
        area: 'Block B',
        description:
            'Count pilgrims per tent in block B against the allocation list.',
        descriptionAr: 'عدّ الحجاج في كل خيمة بالمجمع B مقابل قائمة التسكين.',
        photoRequired: false,
      ),
    ];
  }

  static GmIssue _issue({
    required String id,
    required String title,
    required String titleAr,
    required GmIssueSeverity severity,
    required GmIssueStatus status,
    required String block,
    required String area,
    required String description,
    required String descriptionAr,
    required String reporterName,
    required String reporterPhone,
    required String reportedAt,
    bool assignedToMe = true,
    String contractorName = 'Eng. Sami Al-Mutairi',
    String contractorCompany = 'Al-Bayan MEP Services',
    String contractorPhone = '+966 12 555 0108',
    List<String> photos = const ['Site photo'],
    String? escalatedTo,
    List<GmIssueBlock> blocks = const [],
    String? itemCode,
    GmIssueReply? reply,
    List<GmEvidence> fixEvidences = const [],
    String? resolutionNote,
  }) {
    return GmIssue(
      id: id,
      title: title,
      titleAr: titleAr,
      severity: severity,
      status: status,
      assignedToMe: assignedToMe,
      region: GmRegion.iraq,
      campName: campName,
      areaName: area,
      blockName: block,
      description: description,
      descriptionAr: descriptionAr,
      contractorName: contractorName,
      contractorCompany: contractorCompany,
      contractorPhone: contractorPhone,
      reporterName: reporterName,
      reporterRole: 'Amir · Camp 3 · $block',
      reporterPhone: reporterPhone,
      reportedAtLabel: reportedAt,
      photoLabels: photos,
      escalatedTo: escalatedTo,
      blocks: blocks,
      itemCode: itemCode,
      reply: reply,
      fixEvidences: fixEvidences,
      resolutionNote: resolutionNote,
    );
  }

  static List<GmIssue> initialIssues() {
    return [
      // === ASSIGNED TO ME (5) ===
      _issue(
        id: 'cm-iss-1',
        title: 'HVAC failure · Tent row B-22',
        titleAr: 'عطل التكييف · صف الخيام B-22',
        severity: GmIssueSeverity.critical,
        status: GmIssueStatus.inProgress,
        block: 'Block B',
        area: 'Tent row B-22',
        description: 'Primary HVAC compressor tripped on high head pressure. Indoor tent temperature reached 34 °C. Contractor dispatched with a replacement contactor.',
        descriptionAr: 'توقف ضاغط التكييف الرئيسي بسبب ارتفاع الضغط. وصلت الحرارة داخل الخيام إلى 34 درجة. تم استدعاء المقاول بقطعة بديلة.',
        contractorCompany: 'Al-Bayan MEP Cooling',
        reporterName: 'Tariq Al-Amin',
        reporterPhone: '+966 12 555 0106',
        reportedAt: 'Reported 48m ago',
        photos: const ['Compressor fault code', 'Tent row B-22 thermometer'],
        itemCode: 'ARF-IRQ-C3-T022/AC-01',
      ),
      _issue(
        id: 'cm-iss-2',
        title: 'Water cooler leaking · tent C-07',
        titleAr: 'تسرب من مبرد المياه · الخيمة C-07',
        severity: GmIssueSeverity.high,
        status: GmIssueStatus.open,
        block: 'Block C',
        area: 'Tent C-07',
        description: 'The water cooler at the entrance of tent C-07 is leaking onto the carpet.',
        descriptionAr:
            'مبرد المياه عند مدخل الخيمة C-07 يسرب الماء على السجاد.',
        reporterName: amirCName,
        reporterPhone: '+966 12 555 0103',
        reportedAt: 'Reported 30m ago',
        photos: const ['Cooler leak'],
        itemCode: 'ARF-IRQ-C3-T107/WC-01',
      ),
      _issue(
        id: 'cm-iss-3',
        title: 'Supply crates on walkway · Block A',
        titleAr: 'صناديق إمداد على الممر · المجمع A',
        severity: GmIssueSeverity.high,
        status: GmIssueStatus.acknowledged,
        block: 'Block A',
        area: 'Block A walkway',
        description: 'Supply crates left on the main block A walkway after the morning delivery.',
        descriptionAr:
            'صناديق إمداد متروكة على الممر الرئيسي للمجمع A بعد توريد الصباح.',
        contractorName: 'Logistics desk',
        contractorCompany: 'Camp 3 Supply Team',
        contractorPhone: '+966 12 555 0101',
        reporterName: 'Yusuf Demir',
        reporterPhone: '+966 12 555 0105',
        reportedAt: 'Reported 1h ago',
      ),
      _issue(
        id: 'cm-iss-4',
        title: 'Power board overheating · Block D',
        titleAr: 'ارتفاع حرارة لوحة الكهرباء · المجمع D',
        severity: GmIssueSeverity.critical,
        status: GmIssueStatus.inProgress,
        block: 'Block D',
        area: 'Distribution board D-2',
        description: 'Board D-2 casing is hot to the touch; two breakers tripped twice this morning.',
        descriptionAr:
            'غلاف اللوحة D-2 ساخن عند اللمس؛ فصل قاطعان مرتين هذا الصباح.',
        contractorName: 'Eng. Waleed Nasser',
        contractorCompany: 'Makkah Grid Services',
        contractorPhone: '+966 12 555 0109',
        reporterName: 'Bilal Haddad',
        reporterPhone: '+966 12 555 0107',
        reportedAt: 'Reported 3h ago',
        escalatedTo: 'Supervisor',
        blocks: const [
          GmIssueBlock(
            role: 'Camp Manager',
            reason: 'Needs a load transfer to the region generator; outside camp authority.',
            reasonAr: 'يتطلب نقل الحمل إلى مولد المنطقة؛ خارج صلاحية المخيم.',
            timeLabel: '10:15',
          ),
        ],
      ),
      _issue(
        id: 'cm-iss-5',
        title: 'AC noise complaint · tent C-14',
        titleAr: 'شكوى ضوضاء التكييف · الخيمة C-14',
        severity: GmIssueSeverity.normal,
        status: GmIssueStatus.inProgress,
        block: 'Block C',
        area: 'Tent C-14',
        description: 'Pilgrims report a loud rattling AC unit at night.',
        descriptionAr: 'أبلغ الحجاج عن صوت قعقعة مرتفع من وحدة التكييف ليلاً.',
        reporterName: amirCName,
        reporterPhone: '+966 12 555 0103',
        reportedAt: 'Reported 6h ago',
        itemCode: 'ARF-IRQ-C3-T114/AC-02',
        reply: const GmIssueReply(
          text: 'The rattle is still heard. Tighten the fan cover and send a new photo.',
          textAr: 'ما زال صوت القعقعة مسموعاً. ثبّت غطاء المروحة وأرسل صورة جديدة.',
          isSolution: false,
        ),
      ),

      // === MY TEAM (3): followed by the block Amirs ===
      _issue(
        id: 'cm-iss-6',
        title: 'Broken shower valves · wash block A-02',
        titleAr: 'صمامات دش معطلة · دورات المياه A-02',
        severity: GmIssueSeverity.normal,
        status: GmIssueStatus.inReview,
        assignedToMe: false,
        block: 'Block A',
        area: 'Wash block A-02',
        description: 'Three shower valves are stuck closed.',
        descriptionAr: 'ثلاثة صمامات دش عالقة في وضع الإغلاق.',
        reporterName: 'Yusuf Demir',
        reporterPhone: '+966 12 555 0105',
        reportedAt: 'Reported 3h ago',
        resolutionNote: 'New valves fitted and tested.',
        fixEvidences: [
          GmEvidence(
            id: 'fix-valves',
            capturedAt: DateTime(2027, 5, 14, 12, 40),
            locationLabel: 'Camp 3 · Wash block A-02',
            coordinates: '',
            source: 'camera',
          ),
        ],
      ),
      _issue(
        id: 'cm-iss-7',
        title: 'Torn tent door zip · D-11',
        titleAr: 'سحاب باب خيمة ممزق · D-11',
        severity: GmIssueSeverity.low,
        status: GmIssueStatus.open,
        assignedToMe: false,
        block: 'Block D',
        area: 'Tent D-11',
        description:
            'The door zip of tent D-11 is torn and the door stays open.',
        descriptionAr: 'سحاب باب الخيمة D-11 ممزق والباب يبقى مفتوحاً.',
        contractorName: 'Tent crew',
        contractorCompany: 'Camp 3 Facilities',
        contractorPhone: '+966 12 555 0101',
        reporterName: 'Bilal Haddad',
        reporterPhone: '+966 12 555 0107',
        reportedAt: 'Reported 5h ago',
      ),
      _issue(
        id: 'cm-iss-8',
        title: 'Litter bins full · Gate B',
        titleAr: 'حاويات النفايات ممتلئة · البوابة B',
        severity: GmIssueSeverity.low,
        status: GmIssueStatus.resolved,
        assignedToMe: false,
        block: 'Block B',
        area: 'Gate B',
        description: 'Bins at Gate B overflowing before the noon collection.',
        descriptionAr: 'حاويات البوابة B ممتلئة قبل جمع الظهر.',
        contractorName: 'Cleaning crew',
        contractorCompany: 'Makkah Sanitation Co.',
        contractorPhone: '+966 12 555 0110',
        reporterName: 'Tariq Al-Amin',
        reporterPhone: '+966 12 555 0106',
        reportedAt: 'Reported 9h ago',
      ),
    ];
  }
}
