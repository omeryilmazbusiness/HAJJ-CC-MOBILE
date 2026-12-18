import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/i18n/app_locale.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_api_client.dart';
import 'features/auth/data/token_store.dart';
import 'features/auth/presentation/pages/authenticated_home_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/password_change_page.dart';
import 'features/auth/state/auth_controller.dart';

class HajjMobileApp extends StatefulWidget {
  const HajjMobileApp({
    super.key,
    this.authController,
    this.localeController,
  });

  final AuthController? authController;
  final LocaleController? localeController;

  @override
  State<HajjMobileApp> createState() => _HajjMobileAppState();
}

class _HajjMobileAppState extends State<HajjMobileApp> {
  late final bool _ownsAuthController;
  late final bool _ownsLocaleController;
  AuthApiClient? _ownedApiClient;
  late final AuthController _authController;
  late final LocaleController _localeController;

  @override
  void initState() {
    super.initState();
    _ownsLocaleController = widget.localeController == null;
    _localeController = widget.localeController ?? LocaleController();

    _ownsAuthController = widget.authController == null;
    if (widget.authController != null) {
      _authController = widget.authController!;
    } else {
      final config = AppConfig.fromEnvironment();
      _ownedApiClient = AuthApiClient(
        config: config,
        tokenStore: SecureTokenStore(),
      );
      _authController = AuthController(apiClient: _ownedApiClient!);
    }

    _authController.initialize();
  }

  @override
  void dispose() {
    if (_ownsAuthController) {
      _authController.dispose();
    }
    _ownedApiClient?.dispose();
    if (_ownsLocaleController) {
      _localeController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_authController, _localeController]),
      builder: (context, _) {
        return MaterialApp(
          title: 'HAJJ 360 — EMAAR',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark(),
          home: _buildScreen(),
        );
      },
    );
  }

  Widget _buildScreen() {
    switch (_authController.phase) {
      case AuthPhase.initializing:
        return _SessionCheckingScreen(
          message: _localeController.strings.sessionChecking,
        );
      case AuthPhase.unauthenticated:
        return LoginPage(
          authController: _authController,
          localeController: _localeController,
        );
      case AuthPhase.passwordChangeRequired:
        return PasswordChangePage(
          authController: _authController,
          localeController: _localeController,
        );
      case AuthPhase.authenticated:
        final user = _authController.user;
        if (user == null) {
          return LoginPage(
            authController: _authController,
            localeController: _localeController,
          );
        }
        return AuthenticatedHomePage(
          user: user,
          authController: _authController,
          localeController: _localeController,
        );
    }
  }
}

class _SessionCheckingScreen extends StatelessWidget {
  const _SessionCheckingScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgRight,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.4),
            radius: 1.0,
            colors: [
              AppColors.bgRadialCenter,
              AppColors.bgRight,
            ],
          ),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accentSky,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
