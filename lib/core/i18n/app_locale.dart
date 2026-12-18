import 'package:material_ui/material_ui.dart';

enum AppLocale { en, ar }

class AppStrings {
  const AppStrings({
    required this.brandMark,
    required this.brandTitle,
    required this.commandCenter,
    required this.cityLabel,
    required this.signInTitle,
    required this.identifierLabel,
    required this.identifierPlaceholder,
    required this.passwordLabel,
    required this.passwordPlaceholder,
    required this.showPasswordTooltip,
    required this.hidePasswordTooltip,
    required this.keepSignedIn,
    required this.forgotPassword,
    required this.signInButton,
    required this.signingInButton,
    required this.dividerOr,
    required this.ssoButton,
    required this.helpText,
    required this.missingCredentials,
    required this.invalidCredentials,
    required this.profileNotAuthorized,
    required this.tenantMismatch,
    required this.rateLimitedTemplate,
    required this.rateLimitedGeneric,
    required this.networkError,
    required this.timeoutError,
    required this.unknownError,
    required this.ssoUnavailable,
    required this.forgotPasswordInfo,
    required this.passwordMismatch,
    required this.passwordTooWeak,
    required this.currentPasswordIncorrect,
    required this.passwordChangeTitle,
    required this.passwordChangeSubtitle,
    required this.currentPasswordLabel,
    required this.newPasswordLabel,
    required this.confirmPasswordLabel,
    required this.passwordRequirements,
    required this.updatePasswordButton,
    required this.updatingPasswordButton,
    required this.sessionChecking,
    required this.signOut,
    required this.signOutAll,
    required this.signingOut,
    required this.workspaceActiveTitle,
    required this.workspaceActiveSubtitle,
    required this.tenantLabel,
    required this.rolesLabel,
  });

  final String brandMark;
  final String brandTitle;
  final String commandCenter;
  final String cityLabel;
  final String signInTitle;
  final String identifierLabel;
  final String identifierPlaceholder;
  final String passwordLabel;
  final String passwordPlaceholder;
  final String showPasswordTooltip;
  final String hidePasswordTooltip;
  final String keepSignedIn;
  final String forgotPassword;
  final String signInButton;
  final String signingInButton;
  final String dividerOr;
  final String ssoButton;
  final String helpText;

  final String missingCredentials;
  final String invalidCredentials;
  final String profileNotAuthorized;
  final String tenantMismatch;
  final String rateLimitedTemplate;
  final String rateLimitedGeneric;
  final String networkError;
  final String timeoutError;
  final String unknownError;
  final String ssoUnavailable;
  final String forgotPasswordInfo;
  final String passwordMismatch;
  final String passwordTooWeak;
  final String currentPasswordIncorrect;

  final String passwordChangeTitle;
  final String passwordChangeSubtitle;
  final String currentPasswordLabel;
  final String newPasswordLabel;
  final String confirmPasswordLabel;
  final String passwordRequirements;
  final String updatePasswordButton;
  final String updatingPasswordButton;

  final String sessionChecking;
  final String signOut;
  final String signOutAll;
  final String signingOut;
  final String workspaceActiveTitle;
  final String workspaceActiveSubtitle;
  final String tenantLabel;
  final String rolesLabel;

  String rateLimited(int? seconds) {
    if (seconds != null && seconds > 0) {
      return rateLimitedTemplate.replaceAll('{seconds}', '$seconds');
    }
    return rateLimitedGeneric;
  }

  static const AppStrings en = AppStrings(
    brandMark: 'HAJJ 360',
    brandTitle: 'EMAAR',
    commandCenter: 'Hajj Command Center',
    cityLabel: 'Makkah',
    signInTitle: 'Sign in',
    identifierLabel: 'EMAIL OR STAFF ID',
    identifierPlaceholder: 'name@company.com',
    passwordLabel: 'PASSWORD',
    passwordPlaceholder: '••••••••',
    showPasswordTooltip: 'Show password',
    hidePasswordTooltip: 'Hide password',
    keepSignedIn: 'Keep me signed in',
    forgotPassword: 'Forgot password?',
    signInButton: 'Sign in',
    signingInButton: 'Signing in…',
    dividerOr: 'or',
    ssoButton: 'Continue with company SSO',
    helpText: 'Need access? Contact your company official.',
    missingCredentials: 'Please enter both your Email or Staff ID and password.',
    invalidCredentials:
        'Invalid credentials or account temporarily locked. Please check your details and try again.',
    profileNotAuthorized:
        'Access denied. Your profile is not authorized for this EMAAR command center.',
    tenantMismatch:
        'Access denied. This account does not belong to the EMAAR workspace.',
    rateLimitedTemplate:
        'Too many sign-in attempts. Please wait {seconds}s before trying again.',
    rateLimitedGeneric:
        'Too many sign-in attempts. Please wait a moment and try again.',
    networkError:
        'Unable to reach the authentication server. Verify that the backend API is running.',
    timeoutError:
        'The authentication server did not respond in time. Please try again.',
    unknownError: 'Authentication failed. Please try again.',
    ssoUnavailable:
        'Company SSO is not configured for this environment. Please sign in with your EMAAR credentials.',
    forgotPasswordInfo: 'Password recovery is managed through the GPM Office.',
    passwordMismatch: 'New password and confirmation do not match.',
    passwordTooWeak:
        'Password must be at least 12 characters and include uppercase, lowercase, number, and symbol.',
    currentPasswordIncorrect: 'Current password is incorrect.',
    passwordChangeTitle: 'Update your password',
    passwordChangeSubtitle:
        'Your account requires a new permanent password before entering the EMAAR workspace.',
    currentPasswordLabel: 'CURRENT PASSWORD',
    newPasswordLabel: 'NEW PASSWORD',
    confirmPasswordLabel: 'CONFIRM NEW PASSWORD',
    passwordRequirements:
        'Minimum 12 characters with uppercase, lowercase, number, and symbol.',
    updatePasswordButton: 'Update password & continue',
    updatingPasswordButton: 'Updating…',
    sessionChecking: 'Verifying secure session…',
    signOut: 'Sign out',
    signOutAll: 'Sign out all devices',
    signingOut: 'Signing out…',
    workspaceActiveTitle: 'EMAAR Command Center',
    workspaceActiveSubtitle: 'Mobile session is active and connected to the backend.',
    tenantLabel: 'WORKSPACE',
    rolesLabel: 'ROLES',
  );

  static const AppStrings ar = AppStrings(
    brandMark: 'حج 360',
    brandTitle: 'EMAAR',
    commandCenter: 'مركز قيادة الحج',
    cityLabel: 'مكة المكرمة',
    signInTitle: 'تسجيل الدخول',
    identifierLabel: 'البريد الإلكتروني أو الرقم الوظيفي',
    identifierPlaceholder: 'name@company.com',
    passwordLabel: 'كلمة المرور',
    passwordPlaceholder: '••••••••',
    showPasswordTooltip: 'إظهار كلمة المرور',
    hidePasswordTooltip: 'إخفاء كلمة المرور',
    keepSignedIn: 'إبقائي مسجلاً للدخول',
    forgotPassword: 'نسيت كلمة المرور؟',
    signInButton: 'تسجيل الدخول',
    signingInButton: 'جارٍ تسجيل الدخول…',
    dividerOr: 'أو',
    ssoButton: 'المتابعة عبر الدخول الموحّد للشركة (SSO)',
    helpText: 'تحتاج إلى صلاحية؟ تواصل مع المسؤول الرسمي في شركتك.',
    missingCredentials:
        'يرجى إدخال البريد الإلكتروني أو الرقم الوظيفي وكلمة المرور.',
    invalidCredentials:
        'بيانات الدخول غير صحيحة أو أن الحساب مقفل مؤقتاً. يرجى التحقق والمحاولة مجدداً.',
    profileNotAuthorized:
        'تم رفض الوصول. ملفك غير مخوّل للدخول إلى مركز قيادة إعمار.',
    tenantMismatch: 'تم رفض الوصول. هذا الحساب لا يتبع لمساحة عمل إعمار.',
    rateLimitedTemplate:
        'محاولات تسجيل دخول كثيرة جداً. يرجى الانتظار {seconds} ثانية قبل المحاولة مجدداً.',
    rateLimitedGeneric:
        'محاولات تسجيل دخول كثيرة جداً. يرجى الانتظار قليلاً ثم المحاولة مجدداً.',
    networkError:
        'تعذّر الاتصال بخادم المصادقة. تأكد من تشغيل واجهة الخادم الخلفي.',
    timeoutError: 'انتهت مهلة الاتصال بخادم المصادقة. يرجى المحاولة مرة أخرى.',
    unknownError: 'فشلت عملية المصادقة. يرجى المحاولة مجدداً.',
    ssoUnavailable:
        'الدخول الموحّد (SSO) غير مفعّل في هذه البيئة. يرجى تسجيل الدخول ببيانات حساب إعمار.',
    forgotPasswordInfo:
        'تتم معالجة طلبات استعادة كلمة المرور عبر مكتب إدارة المشاريع (GPM).',
    passwordMismatch: 'كلمة المرور الجديدة وتأكيدها غير متطابقين.',
    passwordTooWeak:
        'يجب أن تتكون كلمة المرور من 12 حرفاً على الأقل وتشمل حرفاً كبيراً وصغيراً ورقماً ورمزاً.',
    currentPasswordIncorrect: 'كلمة المرور الحالية غير صحيحة.',
    passwordChangeTitle: 'تحديث كلمة المرور',
    passwordChangeSubtitle:
        'يتطلب حسابك تعيين كلمة مرور دائمة جديدة قبل الدخول إلى مساحة عمل إعمار.',
    currentPasswordLabel: 'كلمة المرور الحالية',
    newPasswordLabel: 'كلمة المرور الجديدة',
    confirmPasswordLabel: 'تأكيد كلمة المرور الجديدة',
    passwordRequirements:
        '12 حرفاً على الأقل مع حرف كبير، حرف صغير، رقم، ورمز خاص.',
    updatePasswordButton: 'تحديث كلمة المرور والمتابعة',
    updatingPasswordButton: 'جارٍ التحديث…',
    sessionChecking: 'جارٍ التحقق من الجلسة الآمنة…',
    signOut: 'تسجيل الخروج',
    signOutAll: 'تسجيل الخروج من جميع الأجهزة',
    signingOut: 'جارٍ تسجيل الخروج…',
    workspaceActiveTitle: 'مركز قيادة إعمار',
    workspaceActiveSubtitle: 'جلسة الجوال نشطة ومتصلة بالخادم الخلفي.',
    tenantLabel: 'مساحة العمل',
    rolesLabel: 'الأدوار',
  );
}

class LocaleController extends ChangeNotifier {
  AppLocale _locale = AppLocale.en;

  AppLocale get locale => _locale;
  bool get isRtl => _locale == AppLocale.ar;
  TextDirection get textDirection => isRtl ? TextDirection.rtl : TextDirection.ltr;
  AppStrings get strings => _locale == AppLocale.ar ? AppStrings.ar : AppStrings.en;

  void setLocale(AppLocale next) {
    if (_locale == next) return;
    _locale = next;
    notifyListeners();
  }
}
