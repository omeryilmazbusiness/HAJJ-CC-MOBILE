import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/auth_models.dart';
import '../../state/auth_controller.dart';
import '../widgets/brand_hud.dart';

enum _FeedbackKind {
  missingCredentials,
  invalidCredentials,
  profileNotAuthorized,
  tenantMismatch,
  rateLimited,
  networkError,
  timeout,
  unknownError,
  ssoUnavailable,
  forgotPassword,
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
      case _FeedbackKind.ssoUnavailable:
        return t.ssoUnavailable;
      case _FeedbackKind.forgotPassword:
        return t.forgotPasswordInfo;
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

  @override
  Widget build(BuildContext context) {
    final t = widget.localeController.strings;
    final isRtl = widget.localeController.isRtl;

    return Directionality(
      textDirection: widget.localeController.textDirection,
      child: Scaffold(
        backgroundColor: AppColors.bgRight,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 860;
            if (isWide) {
              return Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: _BrandPanel(
                      t: t,
                      isRtl: isRtl,
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: _AuthPanel(
                      localeController: widget.localeController,
                      formContent: _buildForm(t, isRtl),
                    ),
                  ),
                ],
              );
            }

            // Mobile portrait / compact layout
            return Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.7),
                  radius: 1.1,
                  colors: [
                    AppColors.bgRadialCenter,
                    AppColors.bgRadialMid,
                    AppColors.bgRight,
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top bar: HAJJ 360 + EN / عربي switcher
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            t.brandMark,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: isRtl ? 0 : 2.8,
                              color: const Color(0xFFE2E8F0),
                            ),
                          ),
                          _LanguageSwitcher(
                            localeController: widget.localeController,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Compact Brand Hero with animated HUD
                      _BrandHeroCompact(t: t, isRtl: isRtl),
                      const SizedBox(height: 28),

                      // Sign-In Form
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: _buildForm(t, isRtl),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildForm(AppStrings t, bool isRtl) {
    final feedbackText = _resolveFeedbackText(t);
    final isButtonDisabled = _submitting || _cooldownSeconds > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.signInTitle,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w300,
            letterSpacing: -0.5,
            color: AppColors.textBright,
          ),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            width: 44,
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: isRtl ? Alignment.centerRight : Alignment.centerLeft,
                end: isRtl ? Alignment.centerLeft : Alignment.centerRight,
                colors: [
                  AppColors.accentSkyLight.withValues(alpha: 0.8),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),

        // Identifier field
        _FieldLabel(text: t.identifierLabel, isRtl: isRtl),
        const SizedBox(height: 9),
        _CommandTextField(
          key: const Key('login_identifier_field'),
          controller: _identifierController,
          focusNode: _identifierFocus,
          placeholder: t.identifierPlaceholder,
          enabled: !_submitting,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          onChanged: (_) {
            if (_feedback != null) {
              setState(() => _feedback = null);
            }
          },
          onSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: 20),

        // Password field
        _FieldLabel(text: t.passwordLabel, isRtl: isRtl),
        const SizedBox(height: 9),
        _CommandTextField(
          key: const Key('login_password_field'),
          controller: _passwordController,
          focusNode: _passwordFocus,
          placeholder: t.passwordPlaceholder,
          enabled: !_submitting,
          obscureText: !_showPassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onChanged: (_) {
            if (_feedback != null) {
              setState(() => _feedback = null);
            }
          },
          onSubmitted: (_) => _handleSubmit(),
          suffix: IconButton(
            key: const Key('login_password_visibility_toggle'),
            tooltip:
                _showPassword ? t.hidePasswordTooltip : t.showPasswordTooltip,
            onPressed: _submitting
                ? null
                : () => setState(() => _showPassword = !_showPassword),
            icon: Icon(
              _showPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Keep signed in & Forgot password
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: InkWell(
                key: const Key('login_keep_signed_in'),
                borderRadius: BorderRadius.circular(8),
                onTap: _submitting
                    ? null
                    : () => setState(() => _keepSignedIn = !_keepSignedIn),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          color: _keepSignedIn
                              ? AppColors.accentSky
                              : Colors.white.withValues(alpha: 0.06),
                        ),
                        child: _keepSignedIn
                            ? const Icon(
                                Icons.check,
                                size: 13,
                                color: AppColors.onAccent,
                              )
                            : null,
                      ),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Text(
                          t.keepSignedIn,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            TextButton(
              key: const Key('login_forgot_password_button'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _submitting
                  ? null
                  : () {
                      setState(() {
                        _feedback = const _LoginFeedback(
                          kind: _FeedbackKind.forgotPassword,
                          isError: false,
                        );
                      });
                    },
              child: Text(
                t.forgotPassword,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.accentSkyLink,
                ),
              ),
            ),
          ],
        ),

        // Feedback banner
        if (_feedback != null && feedbackText != null) ...[
          const SizedBox(height: 16),
          Container(
            key: const Key('login_feedback_banner'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: _feedback!.isError
                  ? AppColors.feedbackErrorBg
                  : AppColors.feedbackInfoBg,
            ),
            child: Text(
              feedbackText,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: _feedback!.isError
                    ? AppColors.feedbackErrorText
                    : AppColors.feedbackInfoText,
              ),
            ),
          ),
        ],

        const SizedBox(height: 20),

        // Primary Sign In button
        _PrimaryGradientButton(
          key: const Key('login_submit_button'),
          label: _submitting ? t.signingInButton : t.signInButton,
          loading: _submitting,
          onPressed: isButtonDisabled ? null : _handleSubmit,
        ),
        const SizedBox(height: 18),

        // Divider
        Row(
          children: [
            Expanded(
              child: Container(
                height: 1,
                color: const Color(0x1A94A3B8),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                t.dividerOr,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textDim,
                ),
              ),
            ),
            Expanded(
              child: Container(
                height: 1,
                color: const Color(0x1A94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // SSO Button
        SizedBox(
          height: 54,
          child: TextButton(
            key: const Key('login_sso_button'),
            style: TextButton.styleFrom(
              backgroundColor: AppColors.surfaceInputFill,
              foregroundColor: const Color(0xFFE2E8F0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _submitting
                ? null
                : () {
                    setState(() {
                      _feedback = const _LoginFeedback(
                        kind: _FeedbackKind.ssoUnavailable,
                        isError: false,
                      );
                    });
                  },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, size: 16),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    t.ssoButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 26),

        // Offline preview: sign straight in as one of the demo accounts.
        if (widget.authController case final MockGmAuthController mock) ...[
          _DemoAccounts(
            isAr: widget.localeController.locale == AppLocale.ar,
            enabled: !_submitting,
            onPick: mock.loginAs,
          ),
          const SizedBox(height: 22),
        ],

        // Help text
        Text(
          t.helpText,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            height: 1.6,
            color: AppColors.textDim,
          ),
        ),
      ],
    );
  }
}

class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({
    required this.isAr,
    required this.enabled,
    required this.onPick,
  });

  final bool isAr;
  final bool enabled;
  final ValueChanged<MockDemoRole> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isAr ? 'حسابات العرض التجريبي' : 'DEMO ACCOUNTS',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: AppColors.textDim,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _DemoAccountButton(
                key: const Key('login_demo_gm'),
                title: isAr ? 'مدير القطاع' : 'Sector GM',
                subtitle: isAr ? 'فيصل الحربي · عرفات' : 'Faisal Al-Harbi',
                onTap: enabled ? () => onPick(MockDemoRole.sectorGm) : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DemoAccountButton(
                key: const Key('login_demo_supervisor'),
                title: isAr ? 'مشرف المنطقة' : 'Region Supervisor',
                subtitle: isAr ? 'عمر خليفة · العراق' : 'Omar Khalifa',
                onTap: enabled
                    ? () => onPick(MockDemoRole.regionSupervisor)
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _DemoAccountButton(
                key: const Key('login_demo_camp_manager'),
                title: isAr ? 'مدير المخيم' : 'Camp Manager',
                subtitle: isAr ? 'إبراهيم كايا · المخيم 3' : 'Ibrahim Kaya',
                onTap: enabled ? () => onPick(MockDemoRole.campManager) : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DemoAccountButton(
                key: const Key('login_demo_amir'),
                title: isAr ? 'الأمير' : 'Amir',
                subtitle: isAr ? 'خالد ناصر · المجمع C' : 'Khaled Nasser',
                onTap: enabled ? () => onPick(MockDemoRole.amir) : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DemoAccountButton extends StatelessWidget {
  const _DemoAccountButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        backgroundColor: AppColors.surfaceInputFill,
        foregroundColor: const Color(0xFFE2E8F0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      onPressed: onTap,
      child: Column(
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textDim),
          ),
        ],
      ),
    );
  }
}

class _BrandHeroCompact extends StatelessWidget {
  const _BrandHeroCompact({
    required this.t,
    required this.isRtl,
  });

  final AppStrings t;
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const BrandHud(size: 210),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white,
                    AppColors.accentSkyPale,
                    AppColors.accentSkyLight,
                  ],
                  stops: [0.0, 0.55, 1.0],
                ).createShader(bounds),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    t.brandTitle,
                    style: const TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w200,
                      letterSpacing: 10,
                      height: 1.0,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: 180,
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      AppColors.accentSkyLight.withValues(alpha: 0.6),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isRtl ? t.commandCenter : t.commandCenter.toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isRtl ? 14 : 11.5,
                  fontWeight: FontWeight.w300,
                  letterSpacing: isRtl ? 0.5 : 4.2,
                  color: const Color(0xFFCFE8F7),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isRtl ? t.cityLabel : t.cityLabel.toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isRtl ? 12.5 : 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: isRtl ? 0.6 : 4.8,
                  color: AppColors.accentSkyLight.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({
    required this.t,
    required this.isRtl,
  });

  final AppStrings t;
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 0.85,
          colors: [
            AppColors.bgRadialCenter,
            AppColors.bgRadialMid,
            AppColors.bgRadialEdge,
          ],
          stops: [0.0, 0.52, 1.0],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final hudSize =
                  (constraints.biggest.shortestSide * 0.82).clamp(240.0, 620.0);
              return BrandHud(size: hudSize);
            },
          ),
          PositionedDirectional(
            top: 36,
            start: 48,
            child: Text(
              t.brandMark,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: isRtl ? 0 : 3.0,
                color: const Color(0xFFE2E8F0),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white,
                    AppColors.accentSkyPale,
                    AppColors.accentSkyLight,
                  ],
                  stops: [0.0, 0.55, 1.0],
                ).createShader(bounds),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    t.brandTitle,
                    style: const TextStyle(
                      fontSize: 78,
                      fontWeight: FontWeight.w200,
                      letterSpacing: 18,
                      height: 1.0,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: 280,
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      AppColors.accentSkyLight.withValues(alpha: 0.6),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                isRtl ? t.commandCenter : t.commandCenter.toUpperCase(),
                style: TextStyle(
                  fontSize: isRtl ? 18 : 15,
                  fontWeight: FontWeight.w300,
                  letterSpacing: isRtl ? 0.5 : 6.0,
                  color: const Color(0xFFCFE8F7),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isRtl ? t.cityLabel : t.cityLabel.toUpperCase(),
                style: TextStyle(
                  fontSize: isRtl ? 13 : 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: isRtl ? 0.6 : 5.5,
                  color: AppColors.accentSkyLight.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthPanel extends StatelessWidget {
  const _AuthPanel({
    required this.localeController,
    required this.formContent,
  });

  final LocaleController localeController;
  final Widget formContent;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgRight,
        border: BorderDirectional(
          start: BorderSide(color: Color(0x0F94A3B8)),
        ),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: 28,
            end: 32,
            child: _LanguageSwitcher(localeController: localeController),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(40, 76, 40, 40),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: formContent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageSwitcher extends StatelessWidget {
  const _LanguageSwitcher({required this.localeController});

  final LocaleController localeController;

  @override
  Widget build(BuildContext context) {
    final current = localeController.locale;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LangPill(
            key: const Key('lang_en_button'),
            label: 'EN',
            active: current == AppLocale.en,
            onTap: () => localeController.setLocale(AppLocale.en),
          ),
          const SizedBox(width: 4),
          _LangPill(
            key: const Key('lang_ar_button'),
            label: 'عربي',
            active: current == AppLocale.ar,
            onTap: () => localeController.setLocale(AppLocale.ar),
          ),
        ],
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  const _LangPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 30,
        constraints: const BoxConstraints(minWidth: 42),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: active ? const Color(0x1A38BDF8) : Colors.transparent,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: active ? AppColors.accentSkyLight : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({
    required this.text,
    required this.isRtl,
  });

  final String text;
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: isRtl ? 12 : 11,
        fontWeight: FontWeight.w500,
        letterSpacing: isRtl ? 0.2 : 2.0,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _CommandTextField extends StatefulWidget {
  const _CommandTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    required this.enabled,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String placeholder;
  final bool enabled;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  State<_CommandTextField> createState() => _CommandTextFieldState();
}

class _CommandTextFieldState extends State<_CommandTextField> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _focused = widget.focusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: _focused
            ? AppColors.surfaceInputFocus
            : AppColors.surfaceInputFill,
        border: Border(
          bottom: BorderSide(
            color: _focused ? AppColors.borderFocus : AppColors.borderSubtle,
            width: 1,
          ),
        ),
        boxShadow: _focused
            ? const [
                BoxShadow(
                  color: Color(0x1438BDF8),
                  blurRadius: 20,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        enabled: widget.enabled,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: const TextStyle(
          fontSize: 14.5,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: widget.placeholder,
          hintStyle: const TextStyle(
            fontSize: 14,
            color: AppColors.textPlaceholder,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsetsDirectional.fromSTEB(
            16,
            16,
            widget.suffix != null ? 8 : 16,
            16,
          ),
          suffixIcon: widget.suffix,
        ),
      ),
    );
  }
}

class _PrimaryGradientButton extends StatelessWidget {
  const _PrimaryGradientButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    return Opacity(
      opacity: disabled ? 0.65 : 1.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.accentSkyButtonTop,
              AppColors.accentSkyButtonBottom,
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4038BDF8),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onPressed,
            child: SizedBox(
              height: 54,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (loading) ...[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onAccent,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: AppColors.onAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
