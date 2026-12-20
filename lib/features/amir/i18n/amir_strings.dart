import '../../../core/i18n/app_locale.dart';

/// Texts of the Amir field screen (English / Arabic, like the rest of the
/// app).
class AmirStrings {
  const AmirStrings._(this.isAr);

  final bool isAr;

  static AmirStrings of(AppLocale locale) =>
      AmirStrings._(locale == AppLocale.ar);

  // Bottom nav
  String get navMyTasks => isAr ? 'مهامي' : 'My tasks';
  String get navReports => isAr ? 'بلاغاتي' : 'Reports';
  String get navProfile => isAr ? 'الملف' : 'Profile';

  // Tasks
  String get tasksTitle => isAr ? 'مهامي' : 'My tasks';
  String tasksSubtitle(String scope, int open) =>
      isAr ? '$scope · $open مفتوحة' : '$scope · $open open';
  String toDo(int n) => isAr ? 'للتنفيذ · $n' : 'To do · $n';
  String submitted(int n) => isAr ? 'مُرسلة · $n' : 'Submitted · $n';
  String get noTasks => isAr ? 'لا توجد مهام هنا.' : 'No tasks here.';
  String checklistCount(int done, int total) =>
      isAr ? 'القائمة $done/$total' : 'Checklist $done/$total';
  String get overdue => isAr ? 'متأخرة' : 'Overdue';

  // Reports
  String get reportsTitle => isAr ? 'بلاغاتي' : 'My reports';
  String reportsSubtitle(int open) => isAr ? '$open مفتوحة' : '$open open';
  String get reportIssue => isAr ? 'الإبلاغ عن مشكلة' : 'Report an issue';
  String get noReports =>
      isAr ? 'لم ترسل أي بلاغ بعد.' : 'You have not reported any issue yet.';
  String sentTo(String role) => isAr ? 'أُرسل إلى $role' : 'Sent to $role';

  // Report form
  String get newReportTitle => isAr ? 'بلاغ جديد' : 'New report';
  String get whatHappened => isAr ? 'ما المشكلة؟' : 'What is wrong?';
  String get titleHint =>
      isAr ? 'مثال: تسرب مياه في الخيمة C-07' : 'e.g. Water leak in tent C-07';
  String get whereLabel => isAr ? 'أين؟' : 'Where?';
  String get whereHint => isAr ? 'الخيمة أو المكان' : 'Tent or spot';
  String get detailsLabel => isAr ? 'التفاصيل' : 'Details';
  String get detailsHint =>
      isAr ? 'ماذا رأيت؟ (اختياري)' : 'What did you see? (optional)';
  String get severityLabel => isAr ? 'الخطورة' : 'Severity';
  String get evidenceLabel => isAr ? 'صورة الدليل' : 'Evidence photo';
  String get addPhoto => isAr ? 'التقاط صورة' : 'Take photo';
  String get retakePhoto => isAr ? 'إعادة التقاط' : 'Retake';
  String get photoAttached => isAr ? 'تم إرفاق الصورة' : 'Photo attached';
  String get submitReport => isAr ? 'إرسال البلاغ' : 'Send report';
  String get requiredField => isAr ? 'مطلوب' : 'Required';
  String get photoRequired =>
      isAr ? 'أضف صورة دليل قبل الإرسال.' : 'Add an evidence photo first.';
  String reportSentToast(String role) => isAr
      ? 'تم إرسال البلاغ · يتابعه $role'
      : 'Report sent · $role follows up';

  // Profile
  String get myCampManager => isAr ? 'مدير مخيمي' : 'My Camp Manager';
}
