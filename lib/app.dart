import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/i18n/app_locale.dart';
import 'core/theme/app_theme.dart';
import 'features/amir/presentation/amir_shell_page.dart';
import 'features/auth/data/auth_api_client.dart';
import 'features/auth/data/token_store.dart';
import 'features/auth/presentation/pages/authenticated_home_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/password_change_page.dart';
import 'features/auth/models/auth_models.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/auth/state/field_role.dart';
import 'features/camp_manager/presentation/camp_manager_shell_page.dart';
import 'features/gm/presentation/pages/gm_shell_page.dart';
import 'features/supervisor/presentation/supervisor_shell_page.dart';

class HajjMobileApp extends StatefulWidget {
  const HajjMobileApp({
    super.key,
    this.authController,
    this.localeController,
    this.useMockGm,
    this.initialMockRole,
  });

  final AuthController? authController;
  final LocaleController? localeController;

  /// When true, signs in with offline demo accounts instead of the backend
  /// and opens already signed in as [initialMockRole] (tests). Defaults to
  /// the `MOCK_AUTH` dart-define (off): the login screen then signs in
  /// against HAJJ-CC-BE and opens the interface of the user's role, still on
  /// mock data. A `MOCK_AUTH` build starts on the login screen too, which
  /// offers the four demo accounts.
  final bool? useMockGm;

  /// Demo account to open with when [useMockGm] is true; defaults to the
  /// Sector GM.
  final MockDemoRole? initialMockRole;

  @override
  State<HajjMobileApp> createState() => _HajjMobileAppState();
}

class _HajjMobileAppState extends State<HajjMobileApp> {
  late final bool _useMockGm;
  late final bool _ownsAuthController;
  late final bool _ownsLocaleController;
  AuthApiClient? _ownedApiClient;
  AuthController? _authController;
  late final LocaleController _localeController;

  @override
  void initState() {
    super.initState();
    _useMockGm =
        widget.useMockGm ??
        (widget.authController == null &&
            AppConfig.fromEnvironment().useMockAuth);
    _ownsLocaleController = widget.localeController == null;
    _localeController = widget.localeController ?? LocaleController();

    _ownsAuthController = widget.authController == null;
    if (_useMockGm) {
      final config = AppConfig.fromEnvironment();
      _ownedApiClient = AuthApiClient(
        config: config,
        tokenStore: MemoryTokenStore(),
      );
      // Only an explicit `useMockGm: true` (tests) opens signed in; a mock
      // build (MOCK_AUTH) always starts on the login screen.
      _authController = MockGmAuthController(
        apiClient: _ownedApiClient!,
        initialRole: widget.initialMockRole ?? MockDemoRole.sectorGm,
        startSignedIn: widget.useMockGm == true,
      );
    } else if (widget.authController != null) {
      _authController = widget.authController!;
      _authController!.initialize();
    } else {
      final config = AppConfig.fromEnvironment();
      _ownedApiClient = AuthApiClient(
        config: config,
        tokenStore: SecureTokenStore(),
      );
      _authController = AuthController(apiClient: _ownedApiClient!);
      _authController!.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsAuthController) {
      _authController?.dispose();
    }
    _ownedApiClient?.dispose();
    if (_ownsLocaleController) {
      _localeController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      _localeController,
      ?_authController,
    ];
    return AnimatedBuilder(
      animation: Listenable.merge(listenables),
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

  Widget _shellFor(UserProfile user, AuthController auth) =>
      _shellForUser(user, auth, _localeController);

  Widget _buildScreen() {
    final auth = _authController!;
    if (_useMockGm) {
      if (auth.phase == AuthPhase.authenticated) {
        final mockAuth = auth as MockGmAuthController;
        switch (mockAuth.demoRole) {
          case MockDemoRole.regionSupervisor:
            return SupervisorShellPage(
              key: const ValueKey('mock-supervisor'),
              localeController: _localeController,
              onSignOut: auth.logout,
            );
          case MockDemoRole.campManager:
            return CampManagerShellPage(
              key: const ValueKey('mock-camp-manager'),
              localeController: _localeController,
              onSignOut: auth.logout,
            );
          case MockDemoRole.amir:
            return AmirShellPage(
              key: const ValueKey('mock-amir'),
              localeController: _localeController,
              onSignOut: auth.logout,
            );
          case MockDemoRole.sectorGm:
            return GmShellPage(
              key: const ValueKey('mock-gm'),
              localeController: _localeController,
              onSignOut: auth.logout,
            );
        }
      }
      return LoginPage(
        authController: auth,
        localeController: _localeController,
      );
    }
    switch (auth.phase) {
      case AuthPhase.initializing:
        return _SessionCheckingScreen(
          message: _localeController.strings.sessionChecking,
        );
      case AuthPhase.unauthenticated:
        return LoginPage(
          authController: auth,
          localeController: _localeController,
        );
      case AuthPhase.passwordChangeRequired:
        return PasswordChangePage(
          authController: auth,
          localeController: _localeController,
        );
      case AuthPhase.authenticated:
        final user = auth.user;
        if (user == null) {
          return LoginPage(
            authController: auth,
            localeController: _localeController,
          );
        }
        return _shellFor(user, auth);
    }
  }
}

/// Opens the field-leader interface of the signed-in user's role (on mock
/// data, gated by the user's backend permissions); any other role gets the
/// account overview.
Widget _shellForUser(
  UserProfile user,
  AuthController auth,
  LocaleController localeController,
) {
  switch (fieldLeaderRoleOf(user)) {
    case FieldLeaderRole.sectorGm:
      return GmShellPage(
        key: ValueKey('gm-${user.id}'),
        localeController: localeController,
        permissions: user.permissions,
        onSignOut: auth.logout,
      );
    case FieldLeaderRole.regionSupervisor:
      return SupervisorShellPage(
        key: ValueKey('supervisor-${user.id}'),
        localeController: localeController,
        permissions: user.permissions,
        onSignOut: auth.logout,
      );
    case FieldLeaderRole.campManager:
      return CampManagerShellPage(
        key: ValueKey('camp-manager-${user.id}'),
        localeController: localeController,
        permissions: user.permissions,
        onSignOut: auth.logout,
      );
    case FieldLeaderRole.amir:
      return AmirShellPage(
        key: ValueKey('amir-${user.id}'),
        localeController: localeController,
        permissions: user.permissions,
        onSignOut: auth.logout,
      );
    case null:
      return AuthenticatedHomePage(
        user: user,
        authController: auth,
        localeController: localeController,
      );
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
