import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../../core/ui/parts.dart';
import '../../models/auth_models.dart';
import '../../state/auth_controller.dart';
import '../widgets/auth_scroll.dart';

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
  bool _show = false;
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
    Widget field(int order, String hint, TextEditingController c, String key) =>
        Reveal(
          order: order,
          child: LineField(
            fieldKey: Key(key),
            icon: 'key',
            hint: hint,
            controller: c,
            enabled: !_submitting,
            obscure: !_show,
            autofill: [
              order == 2 ? AutofillHints.password : AutofillHints.newPassword,
            ],
            onChanged: (_) {
              if (_errorMessage != null) setState(() => _errorMessage = null);
            },
            top: 8,
            trailing: IconBtn(
              'eye',
              label: _show ? t.hidePasswordTooltip : t.showPasswordTooltip,
              color: _show ? AppColors.sky : AppColors.muted,
              size: 22,
              onTap: () => setState(() => _show = !_show),
            ),
          ),
        );

    return AuthScroll(
      children: [
        const SizedBox(height: 56),
        const Reveal(
          child: Center(
            child: Disc(
              'lock',
              color: AppColors.sky,
              size: 124,
              iconSize: 50,
              pulse: true,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Reveal(
          order: 1,
          child: Text(
            t.passwordChangeTitle,
            textAlign: TextAlign.center,
            style: type(27, weight: w600, color: AppColors.bright),
          ),
        ),
        const SizedBox(height: 22),
        field(
          2,
          t.currentPasswordLabel,
          _currentController,
          'password_current',
        ),
        field(3, t.newPasswordLabel, _newController, 'password_new'),
        field(4, t.confirmPasswordLabel, _confirmController, 'password_repeat'),
        const SizedBox(height: 12),
        AuthFeedback(text: _errorMessage, isError: true),
        const Spacer(),
        const SizedBox(height: 16),
        Reveal(
          order: 5,
          child: Btn(
            key: const Key('password_change_submit'),
            label: t.updatePasswordButton,
            busy: _submitting,
            onTap: _submit,
          ),
        ),
      ],
    );
  }
}
