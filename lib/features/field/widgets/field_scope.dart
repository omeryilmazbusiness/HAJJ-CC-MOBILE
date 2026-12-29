import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/ui/motion.dart';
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

  FieldController get _field =>
      getInheritedWidgetOfExactType<FieldScope>()!.notifier!;
}
