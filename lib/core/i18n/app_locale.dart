import 'package:material_ui/material_ui.dart';

import '../phone/phone.dart';

enum AppLocale { en, ar }

class AppStrings {
  const AppStrings({
    required this.identifierLabel,
    required this.passwordLabel,
    required this.showPasswordTooltip,
    required this.hidePasswordTooltip,
    required this.keepSignedIn,
    required this.forgotPassword,
    required this.signInButton,
    required this.missingCredentials,
    required this.invalidCredentials,
    required this.profileNotAuthorized,
    required this.tenantMismatch,
    required this.rateLimitedTemplate,
    required this.rateLimitedGeneric,
    required this.networkError,
    required this.timeoutError,
    required this.unknownError,
    required this.forgotPasswordInfo,
    required this.forgotPasswordSent,
    required this.forgotPasswordWho,
    required this.passwordMismatch,
    required this.passwordTooWeak,
    required this.currentPasswordIncorrect,
    required this.passwordChangeTitle,
    required this.currentPasswordLabel,
    required this.newPasswordLabel,
    required this.confirmPasswordLabel,
    required this.updatePasswordButton,
    required this.sessionChecking,
    required this.signOut,
    required this.signOutAll,
  });

  final String identifierLabel;
  final String passwordLabel;
  final String showPasswordTooltip;
  final String hidePasswordTooltip;
  final String keepSignedIn;
  final String forgotPassword;
  final String signInButton;

  final String missingCredentials;
  final String invalidCredentials;
  final String profileNotAuthorized;
  final String tenantMismatch;
  final String rateLimitedTemplate;
  final String rateLimitedGeneric;
  final String networkError;
  final String timeoutError;
  final String unknownError;
  final String forgotPasswordInfo;
  final String forgotPasswordSent;
  final String forgotPasswordWho;
  final String passwordMismatch;
  final String passwordTooWeak;
  final String currentPasswordIncorrect;

  final String passwordChangeTitle;
  final String currentPasswordLabel;
  final String newPasswordLabel;
  final String confirmPasswordLabel;
  final String updatePasswordButton;

  final String sessionChecking;
  final String signOut;
  final String signOutAll;

  String rateLimited(int? seconds) {
    if (seconds != null && seconds > 0) {
      return rateLimitedTemplate.replaceAll('{seconds}', '$seconds');
    }
    return rateLimitedGeneric;
  }

  static const AppStrings en = AppStrings(
    identifierLabel: 'Email or staff ID',
    passwordLabel: 'Password',
    showPasswordTooltip: 'Show password',
    hidePasswordTooltip: 'Hide password',
    keepSignedIn: 'Stay signed in',
    forgotPassword: 'Forgot?',
    signInButton: 'Sign in',
    missingCredentials:
        'Please enter both your Email or Staff ID and password.',
    invalidCredentials: 'Invalid credentials or account temporarily locked. Please check your details and try again.',
    profileNotAuthorized: 'Access denied. Your profile is not authorized for this EMAAR command center.',
    tenantMismatch:
        'Access denied. This account does not belong to the EMAAR workspace.',
    rateLimitedTemplate: 'Too many sign-in attempts. Please wait {seconds}s before trying again.',
    rateLimitedGeneric:
        'Too many sign-in attempts. Please wait a moment and try again.',
    networkError:
        'Cannot reach the server. Check your connection and try again.',
    timeoutError:
        'The authentication server did not respond in time. Please try again.',
    unknownError: 'Authentication failed. Please try again.',
    forgotPasswordInfo: 'Password recovery is managed through the GPM Office.',
    forgotPasswordSent:
        'If this account exists, an email with a link is on its way.',
    forgotPasswordWho: 'Write your email first, then tap “Forgot?”.',
    passwordMismatch: 'New password and confirmation do not match.',
    passwordTooWeak: 'Password must be at least 12 characters and include uppercase, lowercase, number, and symbol.',
    currentPasswordIncorrect: 'Current password is incorrect.',
    passwordChangeTitle: 'New password',
    currentPasswordLabel: 'Current',
    newPasswordLabel: 'New, at least 12 characters',
    confirmPasswordLabel: 'Repeat new',
    updatePasswordButton: 'Save',
    sessionChecking: 'Verifying secure session…',
    signOut: 'Sign out',
    signOutAll: 'Sign out everywhere',
  );

  static const AppStrings ar = AppStrings(
    identifierLabel: 'البريد أو الرقم الوظيفي',
    passwordLabel: 'كلمة المرور',
    showPasswordTooltip: 'إظهار كلمة المرور',
    hidePasswordTooltip: 'إخفاء كلمة المرور',
    keepSignedIn: 'البقاء متصلاً',
    forgotPassword: 'نسيت؟',
    signInButton: 'تسجيل الدخول',
    missingCredentials:
        'يرجى إدخال البريد الإلكتروني أو الرقم الوظيفي وكلمة المرور.',
    invalidCredentials: 'بيانات الدخول غير صحيحة أو أن الحساب مقفل مؤقتاً. يرجى التحقق والمحاولة مجدداً.',
    profileNotAuthorized:
        'تم رفض الوصول. ملفك غير مخوّل للدخول إلى مركز قيادة إعمار.',
    tenantMismatch: 'تم رفض الوصول. هذا الحساب لا يتبع لمساحة عمل إعمار.',
    rateLimitedTemplate: 'محاولات تسجيل دخول كثيرة جداً. يرجى الانتظار {seconds} ثانية قبل المحاولة مجدداً.',
    rateLimitedGeneric: 'محاولات تسجيل دخول كثيرة جداً. يرجى الانتظار قليلاً ثم المحاولة مجدداً.',
    networkError: 'تعذّر الاتصال بالخادم. تحقق من الاتصال وحاول مجدداً.',
    timeoutError: 'انتهت مهلة الاتصال بخادم المصادقة. يرجى المحاولة مرة أخرى.',
    unknownError: 'فشلت عملية المصادقة. يرجى المحاولة مجدداً.',
    forgotPasswordInfo:
        'تتم معالجة طلبات استعادة كلمة المرور عبر مكتب إدارة المشاريع (GPM).',
    forgotPasswordSent:
        'إذا كان هذا الحساب موجوداً، فستصلك رسالة بريد إلكتروني فيها رابط.',
    forgotPasswordWho: 'اكتب بريدك الإلكتروني أولاً، ثم اضغط «نسيت؟».',
    passwordMismatch: 'كلمة المرور الجديدة وتأكيدها غير متطابقين.',
    passwordTooWeak: 'يجب أن تتكون كلمة المرور من 12 حرفاً على الأقل وتشمل حرفاً كبيراً وصغيراً ورقماً ورمزاً.',
    currentPasswordIncorrect: 'كلمة المرور الحالية غير صحيحة.',
    passwordChangeTitle: 'كلمة مرور جديدة',
    currentPasswordLabel: 'الحالية',
    newPasswordLabel: 'الجديدة، 12 حرفاً على الأقل',
    confirmPasswordLabel: 'تأكيد الجديدة',
    updatePasswordButton: 'حفظ',
    sessionChecking: 'جارٍ التحقق من الجلسة الآمنة…',
    signOut: 'تسجيل الخروج',
    signOutAll: 'الخروج من كل الأجهزة',
  );
}

class LocaleController extends ChangeNotifier {
  /// Starts in the language of the [phone], or the one chosen last time.
  LocaleController({this._phone}) {
    if (_phone?.language.toLowerCase().startsWith('ar') ?? false) {
      _locale = AppLocale.ar;
    }
    _phone?.read(_key).then((kept) {
      final chosen = AppLocale.values.asNameMap()[kept?.json];
      if (chosen != null && !_picked) _show(chosen);
    }).ignore();
  }

  static const _key = 'language';
  final Phone? _phone;
  bool _picked = false;
  AppLocale _locale = AppLocale.en;

  AppLocale get locale => _locale;
  bool get isRtl => _locale == AppLocale.ar;
  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;
  AppStrings get strings =>
      _locale == AppLocale.ar ? AppStrings.ar : AppStrings.en;

  void setLocale(AppLocale next) {
    _picked = true;
    _phone?.write(_key, next.name).ignore();
    _show(next);
  }

  void _show(AppLocale next) {
    if (_locale == next) return;
    _locale = next;
    notifyListeners();
  }
}
