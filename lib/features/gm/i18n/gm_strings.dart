import '../../../core/i18n/app_locale.dart';
import '../models/gm_models.dart';

class GmStrings {
  const GmStrings._(this.isAr, this.upline);

  final bool isAr;

  /// The viewer's direct superior ("GPM" for a Sector GM, "GM" for a Region
  /// Supervisor): issues are escalated to them.
  final String upline;

  static GmStrings of(AppLocale locale, {String upline = 'GPM'}) =>
      GmStrings._(locale == AppLocale.ar, upline);

  String get brand => isAr ? 'حج 360' : 'HAJJ 360';
  String get switchLangLabel => isAr ? 'EN' : 'عربي';

  // Bottom nav
  String get navCommand => isAr ? 'القيادة' : 'Command';
  String get navTasks => isAr ? 'المهام' : 'Tasks';
  String get navIssues => isAr ? 'البلاغات' : 'Issues';
  String get navTeam => isAr ? 'الفريق' : 'Team';
  String get navSettings => isAr ? 'الإعدادات' : 'Settings';

  // Command screen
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
  String get allCamps => isAr ? 'كل المخيمات' : 'All camps';
  String get allBlocks => isAr ? 'كل المجمعات' : 'All blocks';
  String campLabel(String camp) =>
      isAr ? camp.replaceFirst('Camp', 'المخيم') : camp;
  String blockLabel(String block) =>
      isAr ? block.replaceFirst('Block', 'المجمع') : block;
  String get blockCompletion => isAr ? 'إنجاز المجمعات' : 'Block completion';
  String blocksCount(int n) => isAr ? '$n مجمعات' : '$n blocks';

  // Tasks screen
  String get tasksTitle => isAr ? 'المهام' : 'Tasks';
  String tasksSubtitle(String scope, int open) =>
      isAr ? '$scope · $open مفتوحة' : '$scope · $open open';
  String get filterAll => isAr ? 'الكل' : 'All';
  String get filterActive => isAr ? 'نشط' : 'Active';
  String get filterOverdue => isAr ? 'متأخر' : 'Overdue';
  String get filterRtt => isAr ? 'جاهز للاختبار' : 'RTT';
  String get filterDone => isAr ? 'منجز' : 'Done';

  String taskStatusLabel(GmTaskStatus status) {
    switch (status) {
      case GmTaskStatus.open:
        return isAr ? 'مفتوحة' : 'Open';
      case GmTaskStatus.inProgress:
        return isAr ? 'قيد التنفيذ' : 'In progress';
      case GmTaskStatus.readyToTest:
        return isAr ? 'جاهزة للاختبار' : 'Ready to test';
      case GmTaskStatus.done:
        return isAr ? 'منجزة' : 'Done';
      case GmTaskStatus.cancelled:
        return isAr ? 'ملغاة' : 'Cancelled';
    }
  }
  String assignedToMe(int count) =>
      isAr ? 'المسندة إليّ · $count' : 'Assigned to me · $count';
  String myTeamScope(int count) => isAr ? 'فريقي · $count' : 'My team · $count';
  String get noTasksMatch =>
      isAr ? 'لا توجد مهام مطابقة للتصفية' : 'No tasks match current filters';

  // Task detail
  String get taskDetails => isAr ? 'تفاصيل المهمة' : 'Task Details';
  String get assignedBy => isAr ? 'المُسنِد' : 'Assigned by';
  String get verifier => isAr ? 'المُتحقق' : 'Verifier';
  String get assignee => isAr ? 'المسؤول' : 'Assignee';
  String get photoProof => isAr ? 'إثبات بالصورة' : 'Photo evidence';
  String get requiredLabel => isAr ? 'مطلوب' : 'Required';
  String get optionalLabel => isAr ? 'اختياري' : 'Optional';
  String get checklistTitle => isAr ? 'قائمة التحقق' : 'Checklist';
  String get completeWithPhoto =>
      isAr ? 'إنهاء مع إثبات مصور' : 'Complete with Photo';
  String get viewMember => isAr ? 'عرض المسؤول' : 'View assignee';
  String awaitingVerification(String verifier) => isAr
      ? 'بانتظار التحقق من $verifier'
      : 'Awaiting verification by $verifier';
  String get verifyTask => isAr ? 'تحقق وأنجز المهمة' : 'Verify & mark done';
  String get completedStatus => isAr ? 'منجزة' : 'Done';
  String get cancelledStatus => isAr ? 'ملغاة' : 'Cancelled';
  String get onlyAssigneeSubmits => isAr
      ? 'يرسل المسؤول عن المهمة الإثبات؛ الإسناد من صلاحيات GPM فقط'
      : 'The assignee submits evidence; only GPM assigns tasks';
  String get submittedEvidence => isAr ? 'الأدلة المصورة المرفوعة' : 'Submitted Evidence';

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
  String get signedOutMockToast => isAr
      ? 'تم تسجيل الخروج (الوضع التجريبي)'
      : 'Signed out (Mock Preview Mode)';
  String get issueInReviewToast =>
      isAr ? 'تم الإرسال للاعتماد' : 'Sent for approval';
  String get issueEscalatedToast =>
      isAr ? 'تم إرسال البلاغ إلى ${roleLabel(upline)}' : 'Issue sent to $upline';
  String get finishChecklistFirst => isAr
      ? 'أكمل جميع بنود القائمة لإرسال المهمة مع الصورة.'
      : 'Tick every checklist item to submit the task with a photo.';
  String taskSubmittedToast(String verifier) => isAr
      ? 'تم الإرسال للاختبار · بانتظار $verifier'
      : 'Submitted for test · awaiting $verifier';
  String get taskVerifiedToast =>
      isAr ? 'تم التحقق وإنجاز المهمة' : 'Task verified and done';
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
  String issuesSubtitle(String scope, int open) =>
      isAr ? '$scope · $open مفتوح' : '$scope · $open open';
  String get severityCritical => isAr ? 'حرج' : 'Critical';
  String get severityHigh => isAr ? 'مرتفع' : 'High';
  String get severityNormal => isAr ? 'عادي' : 'Normal';
  String get severityLow => isAr ? 'منخفض' : 'Low';

  /// KPI filter that covers both normal and low severity.
  String get severityNormalOrLow => isAr ? 'عادي/منخفض' : 'Normal/Low';

  String severityLabel(GmIssueSeverity severity) {
    switch (severity) {
      case GmIssueSeverity.critical:
        return severityCritical;
      case GmIssueSeverity.high:
        return severityHigh;
      case GmIssueSeverity.normal:
        return severityNormal;
      case GmIssueSeverity.low:
        return severityLow;
    }
  }
  String get statusBlocked => isAr ? 'متعذّر' : 'Blocked';
  String get statusInReview => isAr ? 'قيد المراجعة' : 'In review';
  String get noIssuesMatch =>
      isAr ? 'لا توجد بلاغات مطابقة للتصفية' : 'No issues match current filters';

  String issueStatusLabel(GmIssueStatus status) {
    switch (status) {
      case GmIssueStatus.pendingVerification:
        return isAr ? 'بانتظار التحقق' : 'Pending verification';
      case GmIssueStatus.open:
        return isAr ? 'مفتوح' : 'Open';
      case GmIssueStatus.acknowledged:
        return isAr ? 'تم الاستلام' : 'Acknowledged';
      case GmIssueStatus.inProgress:
        return isAr ? 'قيد المعالجة' : 'In progress';
      case GmIssueStatus.inReview:
        return statusInReview;
      case GmIssueStatus.resolved:
        return isAr ? 'مكتمل' : 'Completed';
      case GmIssueStatus.closed:
        return isAr ? 'مغلق' : 'Closed';
      case GmIssueStatus.rejected:
        return isAr ? 'مرفوض' : 'Rejected';
    }
  }

  /// Role name in the current language; abbreviations stay as they are.
  String roleLabel(String role) => !isAr
      ? role
      : switch (role) {
          'Camp Manager' => 'مدير المخيم',
          'Supervisor' => 'المشرف',
          'Amir' => 'الأمير',
          _ => role,
        };

  /// Status line of an issue, naming who has it when it is blocked.
  String issueStateLabel(GmIssue issue) {
    final target = issue.escalatedTo;
    if (issue.isEscalated && target != null) {
      return isAr ? 'متعذّر · لدى ${roleLabel(target)}' : 'Blocked · with $target';
    }
    if (issue.isBlockedBelow) {
      final from = roleLabel(issue.blocks.last.role);
      return isAr ? 'متعذّر · من $from' : 'Blocked · from $from';
    }
    return issueStatusLabel(issue.status);
  }

  // Issue detail
  String get issueDetails => isAr ? 'تفاصيل البلاغ' : 'Issue Details';
  String get contractorLabel => isAr ? 'المقاول' : 'Contractor';
  String get reporterLabel => isAr ? 'مُبلّغ البلاغ' : 'Reported by';
  String get photosLabel => isAr ? 'صور البلاغ' : 'Photos';
  String get callContractor => isAr ? 'اتصال بالمقاول' : 'Call Contractor';
  String get callReporter => isAr ? 'اتصال بالمُبلّغ' : 'Call Reporter';
  String get sendForApproval => isAr ? 'إرسال للاعتماد' : 'Send for approval';
  String get markBlocked => isAr ? 'متعذّر الحل' : 'Blocked';
  String get sentUpLabel => isAr ? 'أُرسل للأعلى' : 'Sent up';
  String get sentBackLabel =>
      isAr ? 'أعاده GPM للتصحيح' : 'Sent back by the GPM';
  String get solutionLabel => isAr ? 'الحل من GPM' : 'Solution from the GPM';
  String get fixedStateLabel => isAr ? 'بعد الإصلاح' : 'After the fix';
  String get addPhoto => isAr ? 'إضافة صورة' : 'Add photo';
  String get addVideo => isAr ? 'إضافة فيديو' : 'Add video';
  String get videoAdded => isAr ? 'تمت إضافة الفيديو' : 'Video added';
  String get videoFailed =>
      isAr ? 'تعذّر فتح الفيديو.' : 'Could not open the video.';
  String get requiredShort => isAr ? 'مطلوب' : 'Required';
  String get optionalShort => isAr ? 'اختياري' : 'Optional';
  String get removeLabel => isAr ? 'إزالة' : 'Remove';
  String get fixNoteHint =>
      isAr ? 'ما الذي تم إصلاحه؟ (اختياري)' : 'What was fixed? (optional)';
  String get acknowledgeIssue => isAr ? 'استلام البلاغ' : 'Acknowledge';
  String get startIssueWork => isAr ? 'بدء المعالجة' : 'Start work';
  String get issueAcknowledgedToast =>
      isAr ? 'تم استلام البلاغ' : 'Issue acknowledged';
  String get issueStartedToast =>
      isAr ? 'بدأت معالجة البلاغ' : 'Work on the issue started';
  String get sendToGpm => isAr ? 'إرسال إلى ${roleLabel(upline)}' : 'Send to $upline';
  String get escalateReasonTitle =>
      isAr ? 'لماذا يتعذّر الحل؟' : 'Why can it not be solved?';
  String get escalateReasonHint => isAr ? 'اكتب السبب' : 'Write the reason';
  String get confirmEscalate => isAr ? 'إرسال إلى ${roleLabel(upline)}' : 'Send to $upline';

  // Team screen
  String get myTeamTitle => isAr ? 'فريقي' : 'My Team';
  String teamSubtitle(int count, String scope) =>
      isAr ? '$count شخصاً · $scope' : '$count people · $scope';
  String reportsToRole(String role) =>
      isAr ? 'يتبع لـ · $role' : 'Reports to · $role';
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
  String get openTasksLabel => isAr ? 'مهام مفتوحة' : 'Open tasks';
  String get overdueLabel => isAr ? 'متأخرة' : 'Overdue';
  String get issuesLabel => isAr ? 'بلاغات' : 'Issues';
  String get trackProgress => isAr ? 'تقدم البرامج' : 'Track progress';
  String get activeTasks => isAr ? 'المهام النشطة' : 'Active tasks';
  String get sendMessageTitle => isAr ? 'إرسال رسالة سريعة' : 'Quick Message';
  String get messageHint =>
      isAr ? 'اكتب رسالتك هنا...' : 'Type your message...';
  String get send => isAr ? 'إرسال' : 'Send';

  // Announcements
  String get announcementsTitle => isAr ? 'الإعلانات' : 'Announcements';
  String get readOnlyNotice => isAr
      ? 'للقراءة فقط · النشر متاح لـ GPM ومدير القطاع'
      : 'Read-only · GPM and Sector GMs publish announcements';
  String publishScopeNotice(String scope) => isAr
      ? 'يمكنك النشر إلى $scope'
      : 'You can publish to the $scope';
  String get newAnnouncement => isAr ? 'إعلان جديد' : 'New announcement';
  String get announcementTitleHint => isAr ? 'العنوان' : 'Title';
  String get announcementBodyHint =>
      isAr ? 'نص الإعلان...' : 'Announcement text...';
  String get markUrgent => isAr ? 'عاجل' : 'Urgent';
  String get publish => isAr ? 'نشر' : 'Publish';
  String get announcementPublishedToast =>
      isAr ? 'تم نشر الإعلان' : 'Announcement published';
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
