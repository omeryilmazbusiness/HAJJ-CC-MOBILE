import 'package:material_ui/material_ui.dart';

import '../../supervisor/data/supervisor_mock_data.dart';
import '../models/gm_models.dart';

class GmMockData {
  const GmMockData._();

  static const String gmName = 'Faisal Al-Harbi';
  static const String gmSector = 'Arafat';
  static const String gpmName = 'Abdullah Al-Qahtani';
  static const String gpmPhone = '+966 12 555 0111';

  /// The GM's own id as an assignee.
  static const String selfId = 'gm-self';

  static const int overallCompletion = 83;

  static const List<GmRegionCompletion> regionCompletions = [
    GmRegionCompletion(
      region: GmRegion.egypt,
      campCount: 5,
      completionPercent: 83,
    ),
    GmRegionCompletion(
      region: GmRegion.iraq,
      campCount: 4,
      completionPercent: 80,
    ),
    GmRegionCompletion(
      region: GmRegion.turkiye,
      campCount: 5,
      completionPercent: 85,
    ),
  ];

  static const Map<GmRegion, List<(int, int)>> campCompletions = {
    GmRegion.egypt: [(1, 91), (2, 84), (4, 78), (6, 88), (7, 72)],
    GmRegion.iraq: [(3, 69), (5, 77), (8, 90), (9, 82)],
    GmRegion.turkiye: [(10, 93), (11, 86), (12, 74), (13, 81), (14, 89)],
  };

  static const GmViewerProfile viewer = GmViewerProfile(
    role: GmViewerRole.sectorGm,
    name: gmName,
    nameAr: 'فيصل الحربي',
    initials: 'FH',
    photo: 'assets/images/avatars/891bb.jpg',
    stars: 3,
    roleShort: 'GM · Arafat',
    roleShortAr: 'مدير قطاع · عرفات',
    roleFull: 'General Manager · Arafat',
    roleFullAr: 'المدير العام · عرفات',
    scopeLabel: 'Arafat sector',
    scopeLabelAr: 'قطاع عرفات',
    issuesScopeLabel: 'In my scope',
    issuesScopeLabelAr: 'ضمن نطاقي',
    reportsToRole: 'GPM',
    reportsToName: gpmName,
    reportsToPhone: gpmPhone,
    reportsToInitials: 'AQ',
    reportsToPhoto: 'assets/images/avatars/f4bb5.jpg',
    aboutDescription:
        'Sector GM (Arafat) Mobile Operations Console — Mock Data Mode.',
    aboutDescriptionAr:
        'وحدة عمليات مدير القطاع (عرفات) للجوال — وضع البيانات التجريبية.',
    permissions: GmPermission.sectorGm,
  );

  /// The Sector GM (Arafat) mock data set.
  static const GmScenario scenario = GmScenario(
    viewer: viewer,
    viewerId: selfId,
    overallCompletion: overallCompletion,
    regionCompletions: regionCompletions,
    campCompletions: campCompletions,
    rangeProgramStats: rangeProgramStats,
    tasks: initialTasks,
    issues: initialIssues,
    team: initialTeam,
    announcements: initialAnnouncements,
  );

  static const Map<String, Map<GmProgram, int>> rangeProgramStats = {
    'all_time': {
      GmProgram.imtithal: 91,
      GmProgram.cahiziye: 82,
      GmProgram.qAndQ: 76,
    },
    'this_week': {
      GmProgram.imtithal: 88,
      GmProgram.cahiziye: 79,
      GmProgram.qAndQ: 72,
    },
    'today': {
      GmProgram.imtithal: 94,
      GmProgram.cahiziye: 85,
      GmProgram.qAndQ: 81,
    },
  };

  /// The sector team. Iraq's Camp Managers and Amirs are the Region
  /// Supervisor's team ([SupervisorMockData]), so both views show the same
  /// people.
  static List<GmTeamMember> initialTeam() {
    return [
      ...const [
      GmTeamMember(
        id: 'sup-1',
        name: 'Mansour Al-Zahrani',
        role: GmTeamRole.supervisor,
        assignmentLabel: 'Egypt',
        reportsToLabel: 'Faisal Al-Harbi · GM, Arafat',
        region: GmRegion.egypt,
        phone: '+966 12 555 0112',
        online: true,
        cahiziyeProgress: 78,
        imtithalProgress: 90,
        qAndQProgress: 74,
        avatarAccent: Color(0xFF38BDF8),
      ),
      GmTeamMember(
        id: SupervisorMockData.selfId,
        name: 'Omar Khalifa',
        role: GmTeamRole.supervisor,
        assignmentLabel: 'Iraq',
        reportsToLabel: 'Faisal Al-Harbi · GM, Arafat',
        region: GmRegion.iraq,
        phone: '+966 12 555 0102',
        online: true,
        cahiziyeProgress: 79,
        imtithalProgress: 88,
        qAndQProgress: 73,
        avatarAccent: Color(0xFF34D399),
      ),
      GmTeamMember(
        id: 'sup-3',
        name: 'Yusuf Demir',
        role: GmTeamRole.supervisor,
        assignmentLabel: 'Türkiye',
        reportsToLabel: 'Faisal Al-Harbi · GM, Arafat',
        region: GmRegion.turkiye,
        phone: '+966 12 555 0113',
        online: true,
        cahiziyeProgress: 86,
        imtithalProgress: 92,
        qAndQProgress: 80,
        avatarAccent: Color(0xFFF59E0B),
      ),
      GmTeamMember(
        id: 'cm-1',
        name: 'Hassan Al-Ghamdi',
        role: GmTeamRole.campManager,
        assignmentLabel: 'Camp 7',
        campName: 'Camp 7',
        reportsToLabel: 'Mansour Al-Zahrani · Supervisor, Egypt',
        region: GmRegion.egypt,
        phone: '+966 12 555 0114',
        online: true,
        cahiziyeProgress: 64,
        imtithalProgress: 88,
        qAndQProgress: 71,
        avatarAccent: Color(0xFF34D399),
      ),
      GmTeamMember(
        id: 'cm-3',
        name: 'Tariq Mahmoud',
        role: GmTeamRole.campManager,
        assignmentLabel: 'Camp 11',
        campName: 'Camp 11',
        reportsToLabel: 'Yusuf Demir · Supervisor, Türkiye',
        region: GmRegion.turkiye,
        phone: '+966 12 555 0115',
        online: false,
        cahiziyeProgress: 89,
        imtithalProgress: 94,
        qAndQProgress: 82,
        avatarAccent: Color(0xFF60A5FA),
      ),
      GmTeamMember(
        id: 'cm-4',
        name: 'Fahad Al-Mutairi',
        role: GmTeamRole.campManager,
        assignmentLabel: 'Camp 4',
        campName: 'Camp 4',
        reportsToLabel: 'Mansour Al-Zahrani · Supervisor, Egypt',
        region: GmRegion.egypt,
        phone: '+966 12 555 0116',
        online: true,
        cahiziyeProgress: 72,
        imtithalProgress: 85,
        qAndQProgress: 68,
        avatarAccent: Color(0xFFA78BFA),
      ),
      GmTeamMember(
        id: 'am-1',
        name: 'Khalid Al-Subaie',
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 7 · Block C',
        campName: 'Camp 7',
        reportsToLabel: 'Hassan Al-Ghamdi · Camp Manager, Camp 7',
        region: GmRegion.egypt,
        phone: '+966 12 555 0117',
        online: true,
        cahiziyeProgress: 76,
        imtithalProgress: 90,
        qAndQProgress: 73,
        avatarAccent: Color(0xFF34D399),
      ),
      GmTeamMember(
        id: 'am-2',
        name: 'Mustafa Yilmaz',
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 11 · Block A',
        campName: 'Camp 11',
        reportsToLabel: 'Tariq Mahmoud · Camp Manager, Camp 11',
        region: GmRegion.turkiye,
        phone: '+966 12 555 0118',
        online: true,
        cahiziyeProgress: 91,
        imtithalProgress: 95,
        qAndQProgress: 86,
        avatarAccent: Color(0xFFF59E0B),
      ),
      GmTeamMember(
        id: 'am-3',
        name: 'Ahmed El-Sayed',
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 4 · Block B',
        campName: 'Camp 4',
        reportsToLabel: 'Fahad Al-Mutairi · Camp Manager, Camp 4',
        region: GmRegion.egypt,
        phone: '+966 12 555 0119',
        online: false,
        cahiziyeProgress: 68,
        imtithalProgress: 82,
        qAndQProgress: 70,
        avatarAccent: Color(0xFF38BDF8),
      ),
      GmTeamMember(
        id: 'am-5',
        name: 'Hakan Arslan',
        role: GmTeamRole.amir,
        assignmentLabel: 'Camp 12 · Block D',
        campName: 'Camp 12',
        reportsToLabel: 'Yusuf Demir · Supervisor, Türkiye',
        region: GmRegion.turkiye,
        phone: '+966 12 555 0120',
        online: true,
        cahiziyeProgress: 88,
        imtithalProgress: 93,
        qAndQProgress: 84,
        avatarAccent: Color(0xFFA78BFA),
      ),
    ],
      ...SupervisorMockData.initialTeam(),
    ];
  }

  /// The GM's own tasks, Egypt and Türkiye, and the Iraq region's tasks as
  /// the Region Supervisor sees them (including the Supervisor's own).
  static List<GmTask> initialTasks() {
    return [
      // === ASSIGNED TO ME (3) ===
      const GmTask(
        id: 'task-gm-1',
        title: 'Weekly sector compliance report',
        titleAr: 'تقرير الامتثال الأسبوعي للقطاع',
        program: GmProgram.imtithal,
        status: GmTaskStatus.inProgress,
        progressPercent: 60,
        slaLabel: 'Due in 6h',
        slaLabelAr: 'متبقي 6 ساعات',
        assignedToMe: true,
        assigneeId: selfId,
        assigneeName: gmName,
        assignedByName: '$gpmName (GPM)',
        verifierName: '$gpmName (GPM)',
        photoRequired: true,
        region: GmRegion.egypt,
        campName: 'Arafat Sector HQ',
        areaName: 'All 14 Camps',
        description:
            'Compile Imtithal readiness compliance scores across Egypt, Iraq, and Türkiye camps and attach signed sector verification sheet.',
        descriptionAr:
            'تجميع درجات جاهزية الامتثال عبر مخيمات مصر والعراق وتركيا وإرفاق ورقة التحقق الموقعة للقطاع.',
        checklist: [
          GmChecklistItem(
            id: 'chk-1',
            title: 'Verify fire safety certificates for all 14 camps',
            titleAr: 'التحقق من شهادات السلامة من الحرائق لجميع المخيمات (14)',
            checked: true,
          ),
          GmChecklistItem(
            id: 'chk-2',
            title: 'Confirm supervisor sign-off for Egypt & Iraq zones',
            titleAr: 'تأكيد توقيع المشرفين لمنطقتي مصر والعراق',
            checked: true,
          ),
          GmChecklistItem(
            id: 'chk-3',
            title: 'Attach stamped sector compliance summary photo',
            titleAr: 'إرفاق صورة ملخص الامتثال المختوم للقطاع',
            checked: false,
          ),
        ],
      ),
      const GmTask(
        id: 'task-gm-2',
        title: 'Sector mattress count sign-off',
        titleAr: 'اعتماد جرد الفرشات في القطاع',
        program: GmProgram.qAndQ,
        status: GmTaskStatus.inProgress,
        slaBreached: true,
        progressPercent: 85,
        slaLabel: '3h 5m overdue',
        slaLabelAr: 'متأخر 3 س و 5 د',
        assignedToMe: true,
        assigneeId: selfId,
        assigneeName: gmName,
        assignedByName: '$gpmName (GPM)',
        verifierName: '$gpmName (GPM)',
        photoRequired: true,
        region: GmRegion.iraq,
        campName: 'Camp 3',
        areaName: 'Supply Zone B',
        description:
            'Audit final mattress quantities against Q&Q allocation sheet before pilgrim arrival window and submit photographic proof.',
        descriptionAr:
            'تدقيق الكميات النهائية للفرشات مقارنة بجدول التوزيع قبل وصول الحجاج وتقديم دليل مصور.',
        checklist: [
          GmChecklistItem(
            id: 'chk-4',
            title: 'Reconcile Iraq Camp 3 warehouse tally',
            titleAr: 'مطابقة جرد مستودع مخيم 3 بالعراق',
            checked: true,
          ),
          GmChecklistItem(
            id: 'chk-5',
            title: 'Spot-check tent block B-12 mattress spacing',
            titleAr: 'فحص عشوائي لتوزيع الفرشات في بلوك الخيام B-12',
            checked: true,
          ),
          GmChecklistItem(
            id: 'chk-6',
            title: 'Capture final inventory sign-off photo',
            titleAr: 'التقاط صورة اعتماد الجرد النهائي',
            checked: false,
          ),
        ],
      ),
      const GmTask(
        id: 'task-gm-3',
        title: 'Approve Camp 7 power plan',
        titleAr: 'اعتماد خطة الطاقة لمخيم 7',
        program: GmProgram.cahiziye,
        status: GmTaskStatus.inProgress,
        progressPercent: 30,
        slaLabel: 'Due in 1d 2h',
        slaLabelAr: 'متبقي يوم وساعتان',
        assignedToMe: true,
        assigneeId: selfId,
        assigneeName: gmName,
        assignedByName: '$gpmName (GPM)',
        verifierName: '$gpmName (GPM)',
        photoRequired: true,
        region: GmRegion.egypt,
        campName: 'Camp 7',
        areaName: 'Main Generator Yard',
        description:
            'Review backup generator load balancing plan submitted by Camp 7 Manager and verify redundancy switchboard.',
        descriptionAr:
            'مراجعة خطة موازنة أحمال المولدات الاحتياطية المقدمة من مدير مخيم 7 والتحقق من لوحة التحويل.',
        checklist: [
          GmChecklistItem(
            id: 'chk-7',
            title: 'Review peak kVA load calculation sheet',
            titleAr: 'مراجعة جدول حساب الأحمال القصوى',
            checked: true,
          ),
          GmChecklistItem(
            id: 'chk-8',
            title: 'Confirm standby fuel reserve ≥ 48h',
            titleAr: 'التأكد من احتياطي الوقود لمدة 48 ساعة على الأقل',
            checked: false,
          ),
        ],
      ),

      // === MY TEAM · Egypt and Türkiye (Iraq comes from the Supervisor) ===
      const GmTask(
        id: 'task-tm-1',
        title: 'Power inspection · Tent block C-14',
        titleAr: 'فحص الطاقة · بلوك الخيام C-14',
        program: GmProgram.cahiziye,
        status: GmTaskStatus.inProgress,
        slaBreached: true,
        progressPercent: 64,
        slaLabel: '2h 10m overdue',
        slaLabelAr: 'متأخر 2 س و 10 د',
        assignedToMe: false,
        assigneeId: 'cm-1',
        assigneeName: 'Hassan Al-Ghamdi',
        assignedByName: '$gpmName (GPM)',
        verifierName: '$gmName (GM)',
        photoRequired: true,
        region: GmRegion.egypt,
        campName: 'Camp 7',
        areaName: 'Tent block C-14',
        description:
            'Inspect circuit breakers, grounding rods, and cable insulation across Tent block C-14 before energization.',
        descriptionAr:
            'فحص قواطع الدائرة الكهربائية والتأريض وعزل الكابلات في بلوك الخيام C-14 قبل التشغيل.',
        checklist: [
          GmChecklistItem(
            id: 'chk-9',
            title: 'Thermal scan main distribution board',
            titleAr: 'مسح حراري للوحة التوزيع الرئيسية',
            checked: true,
          ),
          GmChecklistItem(
            id: 'chk-10',
            title: 'Verify waterproof junction covers',
            titleAr: 'التحقق من أغطية التوصيل المقاومة للماء',
            checked: false,
          ),
        ],
      ),
      const GmTask(
        id: 'task-tm-2',
        title: 'Fire extinguisher tag audit',
        titleAr: 'تدقيق بطاقات طفايات الحريق',
        program: GmProgram.cahiziye,
        status: GmTaskStatus.inProgress,
        progressPercent: 55,
        slaLabel: 'Due in 5h',
        slaLabelAr: 'متبقي 5 ساعات',
        assignedToMe: false,
        assigneeId: 'cm-1',
        assigneeName: 'Hassan Al-Ghamdi',
        assignedByName: '$gpmName (GPM)',
        verifierName: 'Mansour Al-Zahrani (Supervisor)',
        photoRequired: true,
        region: GmRegion.egypt,
        campName: 'Camp 7',
        areaName: 'Corridors A–D',
        description:
            'Verify pressure gauges and inspection tags on all 48 fire extinguishers across Camp 7 corridors.',
        descriptionAr:
            'التحقق من مؤشرات الضغط وبطاقات الفحص لجميع طفايات الحريق (48) في ممرات مخيم 7.',
      ),
      const GmTask(
        id: 'task-tm-4',
        title: 'Pilgrim wayfinding signage check',
        titleAr: 'فحص لوحات الإرشاد والتوجيه للحجاج',
        program: GmProgram.qAndQ,
        status: GmTaskStatus.readyToTest,
        progressPercent: 95,
        slaLabel: 'Ready for test',
        slaLabelAr: 'جاهز للاختبار',
        assignedToMe: false,
        assigneeId: 'cm-3',
        assigneeName: 'Tariq Mahmoud',
        assignedByName: '$gpmName (GPM)',
        verifierName: 'Yusuf Demir (Supervisor)',
        photoRequired: true,
        region: GmRegion.turkiye,
        campName: 'Camp 11',
        areaName: 'Gates 1–3',
        description:
            'Confirm bilingual Arabic/Turkish directional signage illumination and mounting stability at all entry gates.',
        descriptionAr:
            'التأكد من إضاءة وثبات اللوحات الإرشادية باللغتين العربية والتركية عند جميع البوابات.',
      ),
      const GmTask(
        id: 'task-tm-5',
        title: 'Kitchen LPG leak sensor calibration',
        titleAr: 'معايرة حساسات تسرب الغاز بالمطبخ',
        program: GmProgram.imtithal,
        status: GmTaskStatus.inProgress,
        progressPercent: 40,
        slaLabel: 'Blocked · Parts pending',
        slaLabelAr: 'محجوب · بانتظار القطع',
        assignedToMe: false,
        assigneeId: 'cm-4',
        assigneeName: 'Fahad Al-Mutairi',
        assignedByName: '$gpmName (GPM)',
        verifierName: 'Mansour Al-Zahrani (Supervisor)',
        photoRequired: true,
        region: GmRegion.egypt,
        campName: 'Camp 4',
        areaName: 'Central Kitchen',
        description:
            'Calibrate gas shutoff valves and sensors in central catering kitchen; awaiting replacement sensor head.',
        descriptionAr:
            'معايرة صمامات إغلاق الغاز والحساسات في المطبخ المركزي؛ بانتظار حساس بديل.',
      ),
      const GmTask(
        id: 'task-tm-7',
        title: 'Egypt zone supervisor readiness sweep',
        titleAr: 'جولة جاهزية مشرف منطقة مصر',
        program: GmProgram.imtithal,
        status: GmTaskStatus.inProgress,
        slaBreached: true,
        progressPercent: 70,
        slaLabel: '1h 20m overdue',
        slaLabelAr: 'متأخر 1 س و 20 د',
        assignedToMe: false,
        assigneeId: 'sup-1',
        assigneeName: 'Mansour Al-Zahrani',
        assignedByName: '$gpmName (GPM)',
        verifierName: '$gmName (GM)',
        photoRequired: false,
        region: GmRegion.egypt,
        campName: 'Egypt Zone (5 camps)',
        areaName: 'All Camps',
        description:
            'Consolidate camp readiness checklists from all 5 Egypt camps prior to evening GPM briefing.',
        descriptionAr:
            'توحيد قوائم الجاهزية من جميع مخيمات مصر الخمسة قبل إحاطة المساء مع GPM.',
      ),
      const GmTask(
        id: 'task-tm-8',
        title: 'Türkiye zone shade canopy inspection',
        titleAr: 'فحص مظلات الظل لمنطقة تركيا',
        program: GmProgram.cahiziye,
        status: GmTaskStatus.inProgress,
        slaBreached: true,
        progressPercent: 78,
        slaLabel: '45m overdue',
        slaLabelAr: 'متأخر 45 دقيقة',
        assignedToMe: false,
        assigneeId: 'sup-3',
        assigneeName: 'Yusuf Demir',
        assignedByName: '$gpmName (GPM)',
        verifierName: '$gmName (GM)',
        photoRequired: true,
        region: GmRegion.turkiye,
        campName: 'Türkiye Zone (5 camps)',
        areaName: 'Main Walkways',
        description:
            'Verify tension cables and anchor bolts on pedestrian shade canopies along primary walkways.',
        descriptionAr:
            'التحقق من كابلات الشد ومسامير التثبيت لمظلات المشاة على الممرات الرئيسية.',
      ),
      const GmTask(
        id: 'task-tm-9',
        title: 'Emergency exit lighting battery test',
        titleAr: 'اختبار بطاريات إضاءة مخارج الطوارئ',
        program: GmProgram.imtithal,
        status: GmTaskStatus.readyToTest,
        progressPercent: 90,
        slaLabel: 'Ready for test',
        slaLabelAr: 'جاهز للاختبار',
        assignedToMe: false,
        assigneeId: 'cm-1',
        assigneeName: 'Hassan Al-Ghamdi',
        assignedByName: '$gpmName (GPM)',
        verifierName: 'Mansour Al-Zahrani (Supervisor)',
        photoRequired: true,
        region: GmRegion.egypt,
        campName: 'Camp 7',
        areaName: 'Block C Exits',
        description:
            'Run 30-minute discharge test on emergency exit lanterns at Block C perimeter exits.',
        descriptionAr:
            'إجراء اختبار تفريغ لمدة 30 دقيقة لمصابيح مخارج الطوارئ في بلوك C.',
      ),
      const GmTask(
        id: 'task-tm-10',
        title: 'Carpet flame-retardant tag verification',
        titleAr: 'التحقق من بطاقات السجاد المقاوم للحريق',
        program: GmProgram.qAndQ,
        status: GmTaskStatus.inProgress,
        progressPercent: 60,
        slaLabel: 'Due in 14h',
        slaLabelAr: 'متبقي 14 ساعة',
        assignedToMe: false,
        assigneeId: 'cm-3',
        assigneeName: 'Tariq Mahmoud',
        assignedByName: '$gpmName (GPM)',
        verifierName: 'Yusuf Demir (Supervisor)',
        photoRequired: true,
        region: GmRegion.turkiye,
        campName: 'Camp 11',
        areaName: 'Tent Block A',
        description:
            'Scan batch tags on newly laid tent carpets to verify Q&Q compliance certificate.',
        descriptionAr:
            'مسح بطاقات الدفعات للسجاد الجديد للتحقق من شهادة مطابقة الجودة.',
      ),
      const GmTask(
        id: 'task-tm-12',
        title: 'Misting fan nozzle pressure test',
        titleAr: 'اختبار ضغط فوهات مراوح الرذاذ',
        program: GmProgram.qAndQ,
        status: GmTaskStatus.inProgress,
        progressPercent: 50,
        slaLabel: 'Due in 16h',
        slaLabelAr: 'متبقي 16 ساعة',
        assignedToMe: false,
        assigneeId: 'sup-3',
        assigneeName: 'Yusuf Demir',
        assignedByName: '$gpmName (GPM)',
        verifierName: '$gmName (GM)',
        photoRequired: false,
        region: GmRegion.turkiye,
        campName: 'Camp 12',
        areaName: 'Courtyard D',
        description:
            'Flush misting lines and test pump pressure across Courtyard D cooling arches.',
        descriptionAr:
            'تنظيف خطوط الرذاذ واختبار ضغط المضخات في أقواس التبريد بساحة D.',
      ),
      ...SupervisorMockData.initialTasks().map(
        (t) => t.copyWith(assignedToMe: false),
      ),
    ];
  }

  static List<GmIssue> initialIssues() {
    return [
      // === ASSIGNED TO ME (Critical) ===
      const GmIssue(
        id: 'iss-2',
        title: 'Exposed cabling near entrance gate',
        titleAr: 'كابلات مكشوفة قرب بوابة الدخول',
        severity: GmIssueSeverity.critical,
        status: GmIssueStatus.acknowledged,
        assignedToMe: true,
        region: GmRegion.egypt,
        campName: 'Camp 7',
        areaName: 'Gate 2 walkway',
        description:
            'Heavy-duty armored cable tray cover dislodged during forklift delivery, exposing energized feeder lines along Gate 2 pedestrian corridor.',
        descriptionAr:
            'تحرك غطاء مجرى الكابلات المدرعة أثناء توصيل المعدات، مما أدى لانكشاف خطوط التغذية قرب ممر المشاة عند البوابة 2.',
        contractorName: 'Eng. Waleed Nasser',
        contractorCompany: 'Makkah Grid Services',
        contractorPhone: '+966 12 555 0109',
        reporterName: 'Hassan Al-Ghamdi',
        reporterRole: 'Camp Manager · Camp 7',
        reporterPhone: '+966 12 555 0114',
        reportedAtLabel: 'Reported 1h 15m ago',
        photoLabels: ['Gate 2 exposed cable tray', 'Temporary safety cones'],
      ),
      const GmIssue(
        id: 'iss-3',
        title: 'Power outage · Tent block C-14',
        titleAr: 'انقطاع الكهرباء · بلوك الخيام C-14',
        severity: GmIssueSeverity.critical,
        status: GmIssueStatus.open,
        assignedToMe: true,
        region: GmRegion.egypt,
        campName: 'Camp 7',
        areaName: 'Tent block C-14',
        description:
            'Sub-distribution breaker tripped twice under lighting + AC load. Backup feed temporarily powering emergency lighting only.',
        descriptionAr:
            'فصل القاطع الفرعي مرتين تحت حمل الإضاءة والتكييف. التغذية الاحتياطية تشغل إضاءة الطوارئ فقط حالياً.',
        contractorName: 'Eng. Waleed Nasser',
        contractorCompany: 'Makkah Grid Services',
        contractorPhone: '+966 12 555 0109',
        reporterName: 'Khalid Al-Subaie',
        reporterRole: 'Amir · Camp 7 Block C',
        reporterPhone: '+966 12 555 0117',
        reportedAtLabel: 'Reported 25m ago',
        photoLabels: ['Sub-panel C-14 tripped breaker'],
      ),

      // === MY TEAM · Egypt and Türkiye ===
      const GmIssue(
        id: 'iss-5',
        title: 'Catering cold-room door seal torn',
        titleAr: 'تلف عازل باب غرفة التبريد بالمطبخ',
        severity: GmIssueSeverity.high,
        status: GmIssueStatus.inProgress,
        assignedToMe: false,
        region: GmRegion.turkiye,
        campName: 'Camp 11',
        areaName: 'Kitchen Cold-Room 1',
        description:
            'Rubber gasket torn along bottom edge causing condensation and temperature drift.',
        descriptionAr:
            'تمزق الحشية المطاطية في أسفل الباب مما يسبب تكثفاً وارتفاعاً تدريجياً بالحرارة.',
        contractorName: 'Murat Kaya',
        contractorCompany: 'Anatolia Catering Infra',
        contractorPhone: '+966 12 555 0121',
        reporterName: 'Tariq Mahmoud',
        reporterRole: 'Camp Manager · Camp 11',
        reporterPhone: '+966 12 555 0115',
        reportedAtLabel: 'Reported 3h ago',
        photoLabels: ['Cold-room gasket tear'],
      ),
      const GmIssue(
        id: 'iss-6',
        title: 'Perimeter fence panel loose',
        titleAr: 'عدم ثبات لوح السياج المحيطي',
        severity: GmIssueSeverity.normal,
        status: GmIssueStatus.open,
        assignedToMe: false,
        region: GmRegion.egypt,
        campName: 'Camp 4',
        areaName: 'North Perimeter Gate',
        description:
            'Two fence clamps loosened near service gate; area cordoned off by Amir.',
        descriptionAr:
            'ارتخاء مشبكين في السياج قرب بوابة الخدمة؛ تم تأمين الموقع مؤقتاً.',
        contractorName: 'Majed Al-Harbi',
        contractorCompany: 'Al-Riyadah Civil Works',
        contractorPhone: '+966 12 555 0122',
        reporterName: 'Fahad Al-Mutairi',
        reporterRole: 'Camp Manager · Camp 4',
        reporterPhone: '+966 12 555 0116',
        reportedAtLabel: 'Reported 4h ago',
        photoLabels: ['North fence clamp'],
      ),
      const GmIssue(
        id: 'iss-7',
        title: 'Generator transfer switch fault',
        titleAr: 'عطل مفتاح التحويل الأوتوماتيكي للمولد',
        severity: GmIssueSeverity.critical,
        status: GmIssueStatus.inProgress,
        escalatedTo: 'GPM',
        assignedToMe: false,
        region: GmRegion.turkiye,
        campName: 'Camp 12',
        areaName: 'Generator Pad A',
        description:
            'ATS controller failed automatic failover test; requires GPM vendor authorization for immediate swap.',
        descriptionAr:
            'فشل مفتاح التحويل الأوتوماتيكي في اختبار التحويل؛ يتطلب اعتماد GPM لاستبدال فوري.',
        contractorName: 'Eng. Sami Al-Mutairi',
        contractorCompany: 'Al-Bayan MEP Cooling',
        contractorPhone: '+966 12 555 0108',
        reporterName: 'Yusuf Demir',
        reporterRole: 'Supervisor · Türkiye',
        reporterPhone: '+966 12 555 0113',
        reportedAtLabel: 'Reported 5h ago',
        photoLabels: ['ATS fault panel'],
        blocks: [
          GmIssueBlock(
            role: 'Camp Manager',
            reason: 'The transfer switch needs a new controller.',
            reasonAr: 'مفتاح التحويل يحتاج وحدة تحكم جديدة.',
            timeLabel: '08:40',
          ),
          GmIssueBlock(
            role: 'Supervisor',
            reason: 'No spare controller in the region.',
            reasonAr: 'لا توجد وحدة تحكم احتياطية في المنطقة.',
            timeLabel: '10:05',
          ),
          GmIssueBlock(
            role: 'GM',
            reason: 'Sector stock is empty; the vendor must send a new unit.',
            reasonAr: 'مخزون القطاع نفد؛ يجب أن يرسل المورد وحدة جديدة.',
            timeLabel: '11:30',
          ),
        ],
      ),
      const GmIssue(
        id: 'iss-9',
        title: 'Shading tarp tear · Courtyard D',
        titleAr: 'تمزق شراع التظليل · ساحة D',
        severity: GmIssueSeverity.high,
        status: GmIssueStatus.inProgress,
        assignedToMe: false,
        region: GmRegion.turkiye,
        campName: 'Camp 12',
        areaName: 'Courtyard D',
        description:
            '1.5m wind tear on overhead shade membrane; contractor crew en route with replacement panel.',
        descriptionAr:
            'تمزق بطول 1.5 متر بسبب الرياح في شراع التظليل؛ فريق المقاول في طريقه بالبديل.',
        contractorName: 'Majed Al-Harbi',
        contractorCompany: 'Al-Riyadah Civil Works',
        contractorPhone: '+966 12 555 0122',
        reporterName: 'Hakan Arslan',
        reporterRole: 'Amir · Camp 12 Block D',
        reporterPhone: '+966 12 555 0120',
        reportedAtLabel: 'Reported 6h ago',
        photoLabels: ['Courtyard D shade tear'],
      ),
      ...SupervisorMockData.initialIssues().map(
        (i) => i.escalatedTo == 'GM'
            ? i.copyWith(assignedToMe: true, clearEscalatedTo: true)
            : i.copyWith(assignedToMe: false),
      ),
    ];
  }

  static List<GmAnnouncement> initialAnnouncements() {
    return const [
      GmAnnouncement(
        id: 'ann-1',
        title: 'The Hajj Minister will visit at 4:30. Everyone prepare your team.',
        titleAr: 'وزير الحج سيزور الساعة 4:30، على الجميع تجهيز فريقه',
        body:
            'The Hajj Minister will visit at 4:30. Everyone must prepare the team under them.',
        bodyAr:
            'وزير الحج سيزور الساعة 4:30. على الجميع تجهيز الفريق الذي تحت إدارته.',
        senderName: 'GPM Office',
        senderRole: 'GPM · Command Office',
        timeAgo: '15:10',
        timeAgoAr: '15:10',
        isUrgent: true,
        read: false,
      ),
      GmAnnouncement(
        id: 'ann-2',
        title: 'Safety briefing · all Camp Managers',
        titleAr: 'إحاطة السلامة · جميع مديري المخيمات',
        body:
            'Mandatory briefing at Sector HQ. Fire exits and crowd flow will be covered.',
        bodyAr:
            'إحاطة إلزامية في مقر القطاع. تشمل مخارج الطوارئ وتدفق الحشود.',
        senderName: 'GPM Office',
        senderRole: 'GPM · Command Office',
        timeAgo: 'Tomorrow 06:00',
        timeAgoAr: 'غداً 06:00',
        isUrgent: false,
        read: false,
      ),
      GmAnnouncement(
        id: 'ann-3',
        title: 'Q&Q Mattress Audit Protocol Updated',
        titleAr: 'تحديث بروتوكول تدقيق الفرشات (Q&Q)',
        body:
            'Photo evidence for mattress sign-offs now automatically stamps GPS coordinates and timestamp. No manual paper logs required.',
        bodyAr:
            'تُختم صور اعتماد الفرشات الآن تلقائياً بالإحداثيات والوقت. لا حاجة للسجلات الورقية اليدوية.',
        senderName: gpmName,
        senderRole: 'GPM · Command Office',
        timeAgo: 'Yesterday',
        timeAgoAr: 'أمس',
        isUrgent: false,
        read: true,
      ),
    ];
  }
}
