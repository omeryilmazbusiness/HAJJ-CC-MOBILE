import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/i18n/app_locale.dart';
import 'core/i18n/lang.dart';
import 'core/phone/phone.dart';
import 'core/theme/app_theme.dart';
import 'core/ui/motion.dart';
import 'core/ui/parts.dart';
import 'features/auth/data/auth_api_client.dart';
import 'features/auth/data/token_store.dart';
import 'features/auth/presentation/pages/authenticated_home_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/password_change_page.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/auth/state/field_role.dart';
import 'features/field/data/field_api.dart';
import 'features/field/data/field_mapper.dart';
import 'features/field/pages/field_shell.dart';
import 'features/field/state/live_field_controller.dart';

class HajjMobileApp extends StatefulWidget {
  const HajjMobileApp({
    super.key,
    this.authController,
    this.localeController,
    this.useMockGm,
    this.initialMockRole,
    this.phone,
  });

  /// The phone this runs on; another one in tests.
  final Phone? phone;

  final AuthController? authController;
  final LocaleController? localeController;

  /// When true, signs in with offline demo accounts instead of the backend
  /// and opens already signed in as [initialMockRole] (tests). Defaults to
  /// the `MOCK_AUTH` dart-define (off): the login screen then signs in
  /// against HAJJ-CC-BE and opens the interface of the user's role with real
  /// data. A `MOCK_AUTH` build starts on the login screen too, which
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
  late final Phone _phone = widget.phone ?? Phone.real();
  late final LocaleController _localeController;
  final _navigator = GlobalKey<NavigatorState>();
  static const double _maxWidth = 480;

  @override
  void initState() {
    super.initState();
    _useMockGm =
        widget.useMockGm ??
        (widget.authController == null &&
            AppConfig.fromEnvironment().useMockAuth);
    _ownsLocaleController = widget.localeController == null;
    _localeController =
        widget.localeController ?? LocaleController(phone: _phone);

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
      _authController = AuthController(
        apiClient: _ownedApiClient!,
        phone: _phone,
      );
      _authController!.initialize();
    }
    _authController!.addListener(_onAuth);
  }

  @override
  void dispose() {
    _authController?.removeListener(_onAuth);
    if (_ownsAuthController) {
      _authController?.dispose();
    }
    _ownedApiClient?.dispose();
    if (_ownsLocaleController) {
      _localeController.dispose();
    }
    super.dispose();
  }

  /// Pages above the shell close when the session ends.
  void _onAuth() {
    if (_authController!.phase != AuthPhase.authenticated) {
      _navigator.currentState?.popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_localeController, ?_authController]),
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigator,
        title: 'HAJJ 360',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(arabic: _localeController.isRtl),
        builder: _frame,
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 900),
          switchInCurve: const Interval(.25, 1, curve: kEase),
          switchOutCurve: const Interval(.45, 1, curve: Curves.easeOut),
          transitionBuilder: _gate,
          child: _buildScreen(),
        ),
      ),
    );
  }

  /// The language and its direction for every page, and the width of a phone
  /// on wider screens.
  Widget _frame(BuildContext context, Widget? child) {
    final media = MediaQuery.of(context);
    final width = media.size.width > _maxWidth ? _maxWidth : media.size.width;
    return LangScope(
      controller: _localeController,
      child: Directionality(
        textDirection: _localeController.textDirection,
        child: ColoredBox(
          color: AppColors.background,
          child: Center(
            child: SizedBox(
              width: width,
              child: MediaQuery(
                data: media.copyWith(size: Size(width, media.size.height)),
                child: ClipRect(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Signing in flies through the radar into the app; signing out goes back.
  static Widget _gate(Widget child, Animation<double> a) => FadeTransition(
    key: child.key,
    opacity: a,
    child: ScaleTransition(
      scale: Tween(
        begin: child.key == const ValueKey('login') ? 1.35 : .86,
        end: 1.0,
      ).animate(a),
      child: child,
    ),
  );

  Widget _buildScreen() {
    final auth = _authController!;
    if (auth.phase == AuthPhase.initializing) {
      return _SessionCheckingScreen(
        key: const ValueKey('checking'),
        message: _localeController.strings.sessionChecking,
      );
    }
    if (auth.phase == AuthPhase.passwordChangeRequired) {
      return PasswordChangePage(
        key: const ValueKey('password'),
        authController: auth,
        localeController: _localeController,
      );
    }
    final user = auth.user;
    if (auth.phase == AuthPhase.unauthenticated || user == null) {
      return LoginPage(
        key: const ValueKey('login'),
        authController: auth,
        localeController: _localeController,
      );
    }
    // The screens of the user's role, with the actions their backend
    // permissions allow; any other role gets the account overview.
    final role = FieldMapper.roleFor(fieldLeaderRoleOf(user));
    if (role == null) {
      return AuthenticatedHomePage(
        key: ValueKey('home-${user.id}'),
        user: user,
        authController: auth,
        localeController: _localeController,
      );
    }
    return FieldShell(
      key: ValueKey('${role.name}-${user.id}'),
      role: role,
      permissions: user.permissions,
      // The demo accounts have no backend.
      controller: auth is MockGmAuthController
          ? null
          : () => LiveFieldController(
              role: role,
              api: FieldApi(auth.apiClient),
              permissions: user.permissions,
              userId: user.id,
              phone: _phone,
              keeps: auth.apiClient.tokenStore.isRemembered,
              onSessionLost: auth.sessionLost,
            ),
      onSignOut: auth.logout,
    );
  }
}

class _SessionCheckingScreen extends StatelessWidget {
  const _SessionCheckingScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Ground(
    child: Semantics(
      label: message,
      child: const Center(child: Radar(size: 170, fast: true)),
    ),
  );
}
