import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../state/field_controller.dart';

/// Hands the state of the field screens to a page.
class FieldScope extends InheritedNotifier<FieldController> {
  const FieldScope({
    super.key,
    required FieldController controller,
    required super.child,
  }) : super(notifier: controller);

  static FieldController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldScope>()!.notifier!;
}

extension FieldContext on BuildContext {
  FieldController get field => FieldScope.of(this);

  /// The text in the current language.
  String t(T text) => isArabic ? text.ar : text.en;

  Future<R?> openField<R>(Widget page) =>
      openPage<R>(this, FieldScope(controller: _field, child: page));

  Future<R?> openFieldSheet<R>(Color color, Widget sheet) => openSheet<R>(
    this,
    color: color,
    builder: (_) => FieldScope(controller: _field, child: sheet),
  );

  void say(T text) => ScaffoldMessenger.of(this).showSnackBar(
    SnackBar(
      backgroundColor: AppColors.sheet,
      // Above the buttons, so a new try is one tap away.
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(22, 0, 22, 116),
      content: Text(t(text), style: type(16)),
    ),
  );

  /// Takes a step. If the backend refuses it, says why and answers null.
  Future<R?> attempt<R>(Future<R> Function() step) async {
    try {
      return await step();
    } on FieldFailure catch (e) {
      if (mounted) say(e.message);
      return null;
    }
  }

  FieldController get _field =>
      getInheritedWidgetOfExactType<FieldScope>()!.notifier!;
}
