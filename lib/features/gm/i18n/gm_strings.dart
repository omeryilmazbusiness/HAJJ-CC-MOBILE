import '../../../core/i18n/app_locale.dart';
import '../models/gm_models.dart';

class GmStrings {
  const GmStrings._(this.isAr);

  final bool isAr;

  static GmStrings of(AppLocale locale) => GmStrings._(locale == AppLocale.ar);

  String get brand => isAr ? 'حج 360' : 'HAJJ 360';
  String get switchLangLabel => isAr ? 'EN' : 'عربي';

  // Bottom nav
  String get navCommand => isAr ? 'القيادة' : 'Command';
  String get navTasks => isAr ? 'المهام' : 'Tasks';
  String get navIssues => isAr ? 'البلاغات' : 'Issues';
  String get navTeam => isAr ? 'الفريق' : 'Team';
  String get navSettings => isAr ? 'الإعدادات' : 'Settings';

  // Command screen
  String get gmRoleShort => isAr ? 'مدير قطاع · عرفات' : 'GM · Arafat';
  String get gmRoleFull =>
      isAr ? 'المدير العام · عرفات' : 'General Manager · Arafat';
  String get completedLabel => isAr ? 'مكتمل' : 'COMPLETED';
  String get campCompletion => isAr ? 'إنجاز المخيمات' : 'Camp completion';
  String campsCount(int n) => isAr ? '$n مخيمات' : '$n camps';
  String get needsAttention => isAr ? 'يتطلب الانتباه' : 'Needs attention';
  String get overdueTaskBadge => isAr ? 'مهمة متأخرة' : 'OVERDUE TASK';
  String get criticalIssueBadge => isAr ? 'بلاغ حرج' : 'CRITICAL ISSUE';

  String chartRangeLabel(String key) {
    switch (key) {
      case 'this_week':
        return isAr ? 'هذا الأسبوع' : 'This week';
      case 'today':
        return isAr ? 'اليوم' : 'Today';
      default:
        return isAr ? 'كل الوقت' : 'All time';
    }
  }

  // Programs
  String programName(GmProgram program) {
    switch (program) {
      case GmProgram.cahiziye:
        return isAr ? 'الجاهزية' : 'Cahiziye';
      case GmProgram.imtithal:
        return isAr ? 'الامتثال' : 'Imtithal';
      case GmProgram.qAndQ:
        return 'Q&Q';
    }
  }

  // Regions
  String regionName(GmRegion region) {
    switch (region) {
      case GmRegion.egypt:
        return isAr ? 'مصر' : 'Egypt';
      case GmRegion.iraq:
        return isAr ? 'العراق' : 'Iraq';
      case GmRegion.turkiye:
        return isAr ? 'تركيا' : 'Türkiye';
    }
  }

  String get allRegions => isAr ? 'كل المناطق' : 'All regions';

  // Tasks screen
  String get tasksTitle => isAr ? 'المهام' : 'Tasks';
  String tasksSubtitle(int open) =>
      isAr ? 'قطاع عرفات · $open مفتوحة' : 'Arafat sector · $open open';
  String get filterAll => isAr ? 'الكل' : 'All';
  String get filterActive => isAr ? 'نشط' : 'Active';
  String get filterBlocked => isAr ? 'محجوب' : 'Blocked';
  String get filterOverdue => isAr ? 'متأخر' : 'Overdue';
  String get filterRtt => isAr ? 'جاهز للاختبار' : 'RTT';
  String assignedToMe(int count) =>
      isAr ? 'المسندة إليّ · $count' : 'Assigned to me · $count';
  String myTeamScope(int count) => isAr ? 'فريقي · $count' : 'My team · $count';
  String get noTasksMatch =>
      isAr ? 'لا توجد مهام مطابقة للتصفية' : 'No tasks match current filters';

  // Task detail
  String get taskDetails => isAr ? 'تفاصيل المهمة' : 'Task Details';
  String get assignedBy => isAr ? 'المُسنِد' : 'Assigned by';
  String get approver => isAr ? 'المُعتمد' : 'Approver';
  String get assignee => isAr ? 'المسؤول' : 'Assignee';
  String get photoProof => isAr ? 'إثبات بالصورة' : 'Photo evidence';
  String get requiredLabel => isAr ? 'مطلوب' : 'Required';
  String get optionalLabel => isAr ? 'اختياري' : 'Optional';
  String get checklistTitle => isAr ? 'قائمة التحقق' : 'Checklist';
  String get completeWithPhoto =>
      isAr ? 'إنهاء مع إثبات مصور' : 'Complete with Photo';
  String get splitAndAssign =>
      isAr ? 'تقسيم وإسناد للفريق' : 'Split & Assign';
  String get reassignViaTeam =>
      isAr ? 'إعادة إسناد عبر صفحة العضو' : 'View Member / Reassign';
  String get pendingApprovalStatus => isAr
      ? 'بانتظار اعتماد مدير المخيم / GPM'
      : 'Pending Camp Manager / GPM approval';
  String get completedStatus => isAr ? 'مكتملة' : 'Completed';
  String get splitModalTitle =>
      isAr ? 'تقسيم وإسناد المهمة' : 'Split & Assign Task';
  String get splitResponsibilityNote => isAr
      ? 'ملاحظة: ستبقى بصفتك مدير القطاع مسؤولاً عن اكتمال المهمة بالكامل.'
      : 'Note: You remain accountable for the overall completion of this task.';
  String get splitNoteHint => isAr
      ? 'اكتب تعليمات واضحة لفريقك...'
      : 'Write instructions for your team...';
  String get confirmSplit => isAr ? 'تأكيد التقسيم والإسناد' : 'Confirm Split';
  String get submittedEvidence => isAr ? 'الأدلة المصورة المرفوعة' : 'Submitted Evidence';
  String get splitHistory => isAr ? 'التوزيع على الفريق' : 'Team Split Assignments';

  // Evidence / Camera
  String get photoRequiredToFinish =>
      isAr ? 'الصورة مطلوبة لإنهاء المهمة' : 'Photo required to finish';
  String get photoOptionalBadge =>
      isAr ? 'إثبات بالصورة (اختياري)' : 'Photo evidence (optional)';
  String get allClearAttention => isAr
      ? 'لا توجد مهام متأخرة أو بلاغات حرجة حالياً'
      : 'No overdue tasks or critical issues right now';
  String callingToast(String name, String phone) =>
      isAr ? 'جارٍ الاتصال بـ $name ($phone)…' : 'Calling $name ($phone)…';
  String messageSentToast(String name) =>
      isAr ? 'تم إرسال الرسالة إلى $name' : 'Message sent to $name';
  String reportsToLine(String label) =>
      isAr ? 'يتبع لـ $label' : 'Reports to $label';
  String get aboutDescription => isAr
      ? 'وحدة عمليات مدير القطاع (عرفات) للجوال — وضع البيانات التجريبية.'
      : 'Sector GM (Arafat) Mobile Operations Console — Mock Data Mode.';
  String get signedOutMockToast => isAr
      ? 'تم تسجيل الخروج (الوضع التجريبي)'
      : 'Signed out (Mock GM Preview Mode)';
  String taskReassignedToast(String name) =>
      isAr ? 'تم إسناد المهمة إلى $name' : 'Task assigned to $name';
  String get issueResolvedToast =>
      isAr ? 'تم تعيين البلاغ كمحلول' : 'Issue marked as resolved';
  String get issueEscalatedToast =>
      isAr ? 'تم إرسال البلاغ إلى GPM' : 'Issue sent to GPM';
  String get taskSubmittedApprovalToast => isAr
      ? 'تم الإرسال وبانتظار اعتماد مدير المخيم / GPM'
      : 'Submitted — pending Camp Manager / GPM approval';
  String get taskCompletedToast =>
      isAr ? 'تم إنهاء المهمة بنجاح' : 'Task completed';
  String taskSplitToast(int count) => isAr
      ? 'تم تقسيم المهمة وإسنادها إلى $count أعضاء'
      : 'Task split and assigned to $count team members';
  String get uploadFromGallery =>
      isAr ? 'رفع من المعرض' : 'Upload from gallery';
  String get evidenceNoteHint =>
      isAr ? 'أضف ملاحظة اختيارية...' : 'Add optional note...';
  String get submitEvidence => isAr ? 'إرسال الإثبات' : 'Submit Evidence';
  String get retake => isAr ? 'إعادة الالتقاط' : 'Retake';
  String get autoStamped =>
      isAr ? 'تم ختم الوقت والموقع تلقائياً' : 'Timestamp & GPS auto-stamped';

  // Issues screen
  String get issuesTitle => isAr ? 'البلاغات' : 'Issues';
  String issuesSubtitle(int open) =>
      isAr ? 'ضمن نطاقي · $open مفتوح' : 'In my scope · $open open';
  String get severityCritical => isAr ? 'حرج' : 'Critical';
  String get severityMajor => isAr ? 'كبير' : 'Major';
  String get severityMinor => isAr ? 'بسيط' : 'Minor';
  String get statusEscalated => isAr ? 'مُصعّد' : 'Escalated';
  String get noIssuesMatch =>
      isAr ? 'لا توجد بلاغات مطابقة للتصفية' : 'No issues match current filters';

  String issueStatusLabel(GmIssueStatus status) {
    switch (status) {
      case GmIssueStatus.open:
        return isAr ? 'مفتوح' : 'Open';
      case GmIssueStatus.investigating:
        return isAr ? 'قيد التحقيق' : 'Investigating';
      case GmIssueStatus.awaitingContractor:
        return isAr ? 'بانتظار المقاول' : 'Awaiting contractor';
      case GmIssueStatus.escalatedToGpm:
        return isAr ? 'مُرسل إلى GPM' : 'Sent to GPM';
      case GmIssueStatus.resolved:
        return isAr ? 'تم الحل' : 'Resolved';
    }
  }

  // Issue detail
  String get issueDetails => isAr ? 'تفاصيل البلاغ' : 'Issue Details';
  String get contractorLabel => isAr ? 'المقاول' : 'Contractor';
  String get reporterLabel => isAr ? 'مُبلّغ البلاغ' : 'Reported by';
  String get photosLabel => isAr ? 'صور البلاغ' : 'Photos';
  String get callContractor => isAr ? 'اتصال بالمقاول' : 'Call Contractor';
  String get callReporter => isAr ? 'اتصال بالمُبلّغ' : 'Call Reporter';
  String get markResolved => isAr ? 'تعيين كمحلول' : 'Mark as Resolved';
  String get sendToGpm => isAr ? 'إرسال إلى GPM' : 'Send to GPM';
  String get escalateReasonTitle =>
      isAr ? 'إرسال البلاغ إلى GPM' : 'Send Issue to GPM';
  String get escalateReasonHint => isAr
      ? 'اذكر سبب عدم إمكانية الحل على مستوى القطاع (مطلوب)...'
      : 'Enter reason for escalation to GPM (required)...';
  String get confirmEscalate => isAr ? 'إرسال إلى GPM' : 'Send to GPM';
  String get escalationReasonLabel =>
      isAr ? 'سبب التصعيد إلى GPM' : 'Escalation Reason';

  // Team screen
  String get myTeamTitle => isAr ? 'فريقي' : 'My Team';
  String teamSubtitle(int count) =>
      isAr ? '$count شخصاً · قطاع عرفات' : '$count people · Arafat sector';
  String get reportsToGpm => isAr ? 'يتبع لـ · GPM' : 'Reports to · GPM';
  String get searchTeamHint =>
      isAr ? 'ابحث بالاسم أو المخيم أو الدور' : 'Search name, camp or role';
  String get roleSupervisors => isAr ? 'المشرفون' : 'Supervisors';
  String get roleCampMgrs => isAr ? 'مديرو المخيمات' : 'Camp Mgrs';
  String get roleAmirs => isAr ? 'الأمراء' : 'Amirs';

  String roleSingle(GmTeamRole role) {
    switch (role) {
      case GmTeamRole.supervisor:
        return isAr ? 'مشرف' : 'Supervisor';
      case GmTeamRole.campManager:
        return isAr ? 'مدير مخيم' : 'Camp Manager';
      case GmTeamRole.amir:
        return isAr ? 'أمير' : 'Amir';
    }
  }

  // Team member detail
  String get actionCall => isAr ? 'اتصال' : 'Call';
  String get actionMessage => isAr ? 'رسالة' : 'Message';
  String get actionAssign => isAr ? 'إسناد' : 'Assign';
  String get openTasksLabel => isAr ? 'مهام مفتوحة' : 'Open tasks';
  String get overdueLabel => isAr ? 'متأخرة' : 'Overdue';
  String get issuesLabel => isAr ? 'بلاغات' : 'Issues';
  String get trackProgress => isAr ? 'تقدم البرامج' : 'Track progress';
  String get activeTasks => isAr ? 'المهام النشطة' : 'Active tasks';
  String get assignExistingTaskTitle =>
      isAr ? 'إسناد مهمة قائمة' : 'Assign Existing Task';
  String get sendMessageTitle => isAr ? 'إرسال رسالة سريعة' : 'Quick Message';
  String get messageHint =>
      isAr ? 'اكتب رسالتك هنا...' : 'Type your message...';
  String get send => isAr ? 'إرسال' : 'Send';

  // Announcements
  String get announcementsTitle =>
      isAr ? 'إعلانات GPM' : 'GPM Announcements';
  String get readOnlyNotice => isAr
      ? 'للقراءة فقط · النشر متاح لـ GPM فقط'
      : 'Read-only · Only GPM can publish announcements';
  String get urgentBadge => isAr ? 'عاجل' : 'URGENT';

  // Settings
  String get settingsTitle => isAr ? 'الإعدادات' : 'Settings';
  String get settingsVersion => 'HAJJ 360 · v1.0';
  String get sectionLanguage => isAr ? 'اللغة' : 'LANGUAGE';
  String get sectionNotifications => isAr ? 'الإشعارات' : 'NOTIFICATIONS';
  String get sectionAccount => isAr ? 'الحساب' : 'ACCOUNT';
  String get notifOverdue => isAr ? 'المهام المتأخرة' : 'Overdue tasks';
  String get notifCritical => isAr ? 'البلاغات الحرجة' : 'Critical issues';
  String get notifAnnouncements => isAr ? 'الإعلانات' : 'Announcements';
  String get notifSound => isAr ? 'الصوت والاهتزاز' : 'Sound & vibration';
  String get aboutLabel => isAr ? 'حول التطبيق' : 'About';
  String get signOutLabel => isAr ? 'تسجيل الخروج' : 'Sign out';
  String get cancel => isAr ? 'إلغاء' : 'Cancel';
  String get close => isAr ? 'إغلاق' : 'Close';
}
