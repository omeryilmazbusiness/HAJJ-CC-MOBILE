import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/auth_models.dart';
import '../../state/auth_controller.dart';

/// Minimal post-login session screen confirming backend authentication and
/// displaying the authenticated profile from `GET /api/v1/me`.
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

    return Directionality(
      textDirection: widget.localeController.textDirection,
      child: Scaffold(
        backgroundColor: AppColors.bgRight,
        appBar: AppBar(
          backgroundColor: AppColors.bgLeft,
          elevation: 0,
          title: Row(
            children: [
              Text(
                t.brandMark,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2.2,
                  color: Color(0xFFE2E8F0),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '/',
                style: TextStyle(color: Color(0x4D94A3B8)),
              ),
              const SizedBox(width: 10),
              Text(
                user.tenant.name.isNotEmpty
                    ? user.tenant.name.toUpperCase()
                    : t.brandTitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accentSky.withValues(alpha: 0.14),
                            ),
                            child: const Icon(
                              Icons.verified_user_outlined,
                              color: AppColors.accentSky,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName.isNotEmpty
                                      ? user.fullName
                                      : user.primaryIdentifier,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textBright,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.primaryIdentifier,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        t.workspaceActiveSubtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (user.roles.isNotEmpty) ...[
                        Text(
                          t.rolesLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.6,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: user.roles
                              .map(
                                (role) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: AppColors.accentEmerald
                                        .withValues(alpha: 0.12),
                                    border: Border.all(
                                      color: AppColors.accentEmerald
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Text(
                                    role.roleName,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.accentEmerald,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 24),
                      ],
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          key: const Key('home_sign_out_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accentSky,
                            foregroundColor: AppColors.onAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _signingOut
                              ? null
                              : () => _handleSignOut(allDevices: false),
                          child: Text(
                            _signingOut ? t.signingOut : t.signOut,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        key: const Key('home_sign_out_all_button'),
                        onPressed: _signingOut
                            ? null
                            : () => _handleSignOut(allDevices: true),
                        child: Text(
                          t.signOutAll,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
