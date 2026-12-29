import 'package:material_ui/material_ui.dart';

import 'app_locale.dart';

/// Hands the language controller to every screen.
class LangScope extends InheritedNotifier<LocaleController> {
  const LangScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LangScope>()!.notifier!;
}

extension LangContext on BuildContext {
  bool get isArabic => LangScope.of(this).isRtl;

  /// Picks the text of the current language.
  String l(String en, String ar) => isArabic ? ar : en;
}
