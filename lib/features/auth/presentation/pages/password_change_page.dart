import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/auth_models.dart';
import '../../state/auth_controller.dart';

class PasswordChangePage extends StatefulWidget {
  const PasswordChangePage({
    super.key,
    required this.authController,
    required this.localeController,
  });

  final AuthController authController;
  final LocaleController localeController;

  @override
  State<PasswordChangePage> createState() => _PasswordChangePageState();
}

class _PasswordChangePageState extends State<PasswordChangePage> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final t = widget.localeController.strings;
    final current = _currentController.text;
    final next = _newController.text;
    final confirm = _confirmController.text;

    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      setState(() => _errorMessage = t.missingCredentials);
      return;
    }
    if (next != confirm) {
      setState(() => _errorMessage = t.passwordMismatch);
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await widget.authController.completePasswordChange(
        currentPassword: current,
        newPassword: next,
      );
    } on AuthApiError catch (err) {
      if (!mounted) return;
      final message = switch (err.code) {
        AuthErrorCode.currentPasswordIncorrect => t.currentPasswordIncorrect,
        AuthErrorCode.passwordInvalid => t.passwordTooWeak,
        AuthErrorCode.networkError => t.networkError,
        AuthErrorCode.timeout => t.timeoutError,
        _ => err.message,
      };
      setState(() => _errorMessage = message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = t.unknownError);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.localeController.strings;

    return Directionality(
      textDirection: widget.localeController.textDirection,
      child: Scaffold(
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
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          t.passwordChangeTitle,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textBright,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          t.passwordChangeSubtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildPasswordField(
                          label: t.currentPasswordLabel,
                          controller: _currentController,
                        ),
                        const SizedBox(height: 16),
                        _buildPasswordField(
                          label: t.newPasswordLabel,
                          controller: _newController,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.passwordRequirements,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textDim,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildPasswordField(
                          label: t.confirmPasswordLabel,
                          controller: _confirmController,
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: AppColors.feedbackErrorBg,
                            ),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.feedbackErrorText,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 50,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.accentSky,
                              foregroundColor: AppColors.onAccent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _submitting ? null : _submit,
                            child: Text(
                              _submitting
                                  ? t.updatingPasswordButton
                                  : t.updatePasswordButton,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () => widget.authController.logout(),
                          child: Text(
                            t.signOut,
                            style: const TextStyle(color: AppColors.textMuted),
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
      ),
    );
  }

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: true,
          enabled: !_submitting,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceInputFill,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderSubtle),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderFocus),
            ),
          ),
        ),
      ],
    );
  }
}
