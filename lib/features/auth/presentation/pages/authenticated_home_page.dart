import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../../../core/i18n/lang.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../../core/ui/parts.dart';
import '../../models/auth_models.dart';
import '../../state/auth_controller.dart';
import '../widgets/auth_scroll.dart';

/// Shown to a signed-in user whose role has no screens in this app: who they
/// are (`GET /api/v1/me`) and the way out.
class AuthenticatedHomePage extends StatefulWidget {
  const AuthenticatedHomePage({
    super.key,
    required this.user,
    required this.authController,
    required this.localeController,
  });

  final UserProfile user;
  final AuthController authController;
  final LocaleController localeController;

  @override
  State<AuthenticatedHomePage> createState() => _AuthenticatedHomePageState();
}

class _AuthenticatedHomePageState extends State<AuthenticatedHomePage> {
  bool _signingOut = false;

  Future<void> _handleSignOut({required bool allDevices}) async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      if (allDevices) {
        await widget.authController.logoutAll();
      } else {
        await widget.authController.logout();
      }
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.localeController.strings;
    final user = widget.user;
    final name = user.fullName.isNotEmpty
        ? user.fullName
        : user.primaryIdentifier;
    final initials = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first.toUpperCase())
        .join();
    final roles = user.roles.map((r) => r.roleName).toSet();

    return AuthScroll(
      children: [
        const Spacer(),
        Reveal(
          child: Center(
            child: Ring(
              value: 100,
              color: AppColors.sky,
              size: 128,
              width: 2,
              child: Text(
                initials,
                style: figure(40, color: const Color(0xFFD7E5F3)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Reveal(
          order: 1,
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: type(28, weight: w600, color: AppColors.bright),
          ),
        ),
        const SizedBox(height: 6),
        for (final role in roles)
          Reveal(
            order: 2,
            child: Text(
              role,
              textAlign: TextAlign.center,
              style: type(16, line: 24, color: AppColors.mutedLight),
            ),
          ),
        const SizedBox(height: 20),
        Reveal(
          order: 3,
          child: Text(
            context.l(
              'No screens for this role yet.',
              'لا توجد شاشات لهذا الدور بعد.',
            ),
            textAlign: TextAlign.center,
            style: type(15, line: 22, color: AppColors.muted),
          ),
        ),
        const Spacer(),
        const SizedBox(height: 20),
        Btn(
          key: const Key('home_sign_out_button'),
          kind: BtnKind.soft,
          softColor: AppColors.skyPale,
          icon: 'exit',
          turnIcon: true,
          label: t.signOut,
          busy: _signingOut,
          onTap: () => _handleSignOut(allDevices: false),
        ),
        const SizedBox(height: 8),
        Tap(
          key: const Key('home_sign_out_all_button'),
          onTap: _signingOut ? null : () => _handleSignOut(allDevices: true),
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                t.signOutAll,
                style: type(15, color: AppColors.skyPale),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
