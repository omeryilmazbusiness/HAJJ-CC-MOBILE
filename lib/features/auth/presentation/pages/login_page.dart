import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../../core/ui/parts.dart';
import '../../models/auth_models.dart';
import '../../state/auth_controller.dart';
import '../widgets/auth_scroll.dart';

enum _FeedbackKind {
  missingCredentials,
  invalidCredentials,
  profileNotAuthorized,
  tenantMismatch,
  rateLimited,
  networkError,
  timeout,
  unknownError,
  forgotPassword,
  forgotPasswordSent,
  forgotPasswordWho,
}

class _LoginFeedback {
  const _LoginFeedback({
    required this.kind,
    required this.isError,
    this.retryAfterSeconds,
  });

  final _FeedbackKind kind;
  final bool isError;
  final int? retryAfterSeconds;
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.authController,
    required this.localeController,
  });

  final AuthController authController;
  final LocaleController localeController;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _identifierFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _showPassword = false;
  bool _keepSignedIn = true;
  bool _submitting = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  _LoginFeedback? _feedback;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _identifierController.dispose();
    _passwordController.dispose();
    _identifierFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  _FeedbackKind _mapErrorToFeedback(AuthErrorCode code) {
    switch (code) {
      case AuthErrorCode.invalidCredentials:
        return _FeedbackKind.invalidCredentials;
      case AuthErrorCode.profileNotAuthorized:
        return _FeedbackKind.profileNotAuthorized;
      case AuthErrorCode.tenantMismatch:
        return _FeedbackKind.tenantMismatch;
      case AuthErrorCode.rateLimited:
        return _FeedbackKind.rateLimited;
      case AuthErrorCode.networkError:
        return _FeedbackKind.networkError;
      case AuthErrorCode.timeout:
        return _FeedbackKind.timeout;
      default:
        return _FeedbackKind.unknownError;
    }
  }

  String? _resolveFeedbackText(AppStrings t) {
    final fb = _feedback;
    if (fb == null) return null;
    switch (fb.kind) {
      case _FeedbackKind.missingCredentials:
        return t.missingCredentials;
      case _FeedbackKind.invalidCredentials:
        return t.invalidCredentials;
      case _FeedbackKind.profileNotAuthorized:
        return t.profileNotAuthorized;
      case _FeedbackKind.tenantMismatch:
        return t.tenantMismatch;
      case _FeedbackKind.rateLimited:
        return t.rateLimited(
          _cooldownSeconds > 0 ? _cooldownSeconds : fb.retryAfterSeconds,
        );
      case _FeedbackKind.networkError:
        return t.networkError;
      case _FeedbackKind.timeout:
        return t.timeoutError;
      case _FeedbackKind.unknownError:
        return t.unknownError;
      case _FeedbackKind.forgotPassword:
        return t.forgotPasswordInfo;
      case _FeedbackKind.forgotPasswordSent:
        return t.forgotPasswordSent;
      case _FeedbackKind.forgotPasswordWho:
        return t.forgotPasswordWho;
    }
  }

  Future<void> _handleSubmit() async {
    if (_submitting || _cooldownSeconds > 0) return;

    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      setState(() {
        _feedback = const _LoginFeedback(
          kind: _FeedbackKind.missingCredentials,
          isError: true,
        );
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _feedback = null;
    });

    try {
      await widget.authController.login(
        identifier: identifier,
        password: password,
        rememberDevice: _keepSignedIn,
      );
      if (mounted) {
        _passwordController.clear();
      }
    } on AuthApiError catch (err) {
      if (!mounted) return;
      if (err.code == AuthErrorCode.rateLimited &&
          err.retryAfterSeconds != null &&
          err.retryAfterSeconds! > 0) {
        _startCooldown(err.retryAfterSeconds!);
      }
      setState(() {
        _feedback = _LoginFeedback(
          kind: _mapErrorToFeedback(err.code),
          isError: true,
          retryAfterSeconds: err.retryAfterSeconds,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _feedback = const _LoginFeedback(
          kind: _FeedbackKind.unknownError,
          isError: true,
        );
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _clearFeedback(String _) {
    if (_feedback != null) setState(() => _feedback = null);
  }

  void _inform(_FeedbackKind kind, {bool isError = false}) =>
      setState(() => _feedback = _LoginFeedback(kind: kind, isError: isError));

  /// Has a link to a new password mailed, where the backend can.
  Future<void> _forgot() async {
    final auth = widget.authController, who = _identifierController.text.trim();
    if (auth is MockGmAuthController) {
      return _inform(_FeedbackKind.forgotPassword);
    }
    if (who.isEmpty) return _inform(_FeedbackKind.forgotPasswordWho);
    setState(() => _submitting = true);
    try {
      final can = await auth.apiClient.canResetPassword();
      if (can) await auth.apiClient.forgotPassword(who);
      if (!mounted) return;
      _inform(
        can ? _FeedbackKind.forgotPasswordSent : _FeedbackKind.forgotPassword,
      );
    } on AuthApiError catch (e) {
      if (mounted) _inform(_mapErrorToFeedback(e.code), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.localeController.strings;
    final feedback = _resolveFeedbackText(t);
    return AuthScroll(
      children: [
        const SizedBox(height: 26),
        Reveal(
          child: Center(child: Radar(fast: _submitting)),
        ),
        const SizedBox(height: 20),
        const Reveal(order: 2, child: Center(child: Wordmark(size: 27))),
        const SizedBox(height: 14),
        Reveal(
          order: 3,
          child: LineField(
            fieldKey: const Key('login_identifier_field'),
            icon: 'person',
            hint: t.identifierLabel,
            controller: _identifierController,
            focus: _identifierFocus,
            enabled: !_submitting,
            keyboard: TextInputType.emailAddress,
            action: TextInputAction.next,
            autofill: const [AutofillHints.username, AutofillHints.email],
            onChanged: _clearFeedback,
            onSubmitted: (_) => _passwordFocus.requestFocus(),
            top: 8,
          ),
        ),
        Reveal(
          order: 4,
          child: LineField(
            fieldKey: const Key('login_password_field'),
            icon: 'key',
            hint: t.passwordLabel,
            controller: _passwordController,
            focus: _passwordFocus,
            enabled: !_submitting,
            obscure: !_showPassword,
            action: TextInputAction.done,
            autofill: const [AutofillHints.password],
            onChanged: _clearFeedback,
            onSubmitted: (_) => _handleSubmit(),
            top: 8,
            trailing: IconBtn(
              'eye',
              key: const Key('login_password_visibility_toggle'),
              label: _showPassword
                  ? t.hidePasswordTooltip
                  : t.showPasswordTooltip,
              color: _showPassword ? AppColors.sky : AppColors.muted,
              size: 22,
              onTap: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
        ),
        Reveal(
          order: 5,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                Expanded(
                  child: Tap(
                    key: const Key('login_keep_signed_in'),
                    toggled: _keepSignedIn,
                    onTap: _submitting
                        ? null
                        : () => setState(() => _keepSignedIn = !_keepSignedIn),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Toggle(on: _keepSignedIn),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            t.keepSignedIn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(15, color: AppColors.soft),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Tap(
                  key: const Key('login_forgot_password_button'),
                  onTap: _submitting ? null : _forgot,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      t.forgotPassword,
                      style: type(15, color: AppColors.soft),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AuthFeedback(
          key: const Key('login_feedback_banner'),
          text: feedback,
          isError: _feedback?.isError ?? true,
        ),
        const Spacer(),
        const SizedBox(height: 16),
        Reveal(
          order: 6,
          child: Btn(
            key: const Key('login_submit_button'),
            label: t.signInButton,
            busy: _submitting,
            onTap: _cooldownSeconds > 0 ? null : _handleSubmit,
          ),
        ),
        const SizedBox(height: 20),
        // Offline preview: sign straight in as one of the demo accounts.
        if (widget.authController case final MockGmAuthController mock)
          _DemoAccounts(onPick: _submitting ? null : mock.loginAs),
      ],
    );
  }
}

class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.onPick});

  final ValueChanged<MockDemoRole>? onPick;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (role, key, name) in const [
        (MockDemoRole.sectorGm, 'login_demo_gm', 'GM'),
        (MockDemoRole.regionSupervisor, 'login_demo_supervisor', 'Supervisor'),
        (MockDemoRole.campManager, 'login_demo_camp_manager', 'Manager'),
        (MockDemoRole.amir, 'login_demo_amir', 'Amir'),
      ])
        Expanded(
          child: Tap(
            key: Key(key),
            onTap: onPick == null ? null : () => onPick!(role),
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text(name, style: type(14, color: AppColors.muted)),
              ),
            ),
          ),
        ),
    ],
  );
}
