import 'package:material_ui/material_ui.dart';

import '../ui/motion.dart';

/// Colours of the GPM web screens.
abstract final class AppColors {
  static const background = Color(0xFF080C14);
  static const glow = Color(0xFF12304F);
  static const sheet = Color(0xFF0B1220);

  static const bright = Color(0xFFF8FAFC);
  static const text = Color(0xFFF1F5F9);
  static const soft = Color(0xFFCBD5E1);
  static const muted = Color(0xFF8A9AB1);
  static const mutedLight = Color(0xFFA9B8CB);
  static const line = Color(0x4794BEE6);
  static const track = Color(0x2B94A3B8);

  static const sky = Color(0xFF38BDF8);
  static const skyLight = Color(0xFF7DD3FC);
  static const skyPale = Color(0xFF9FD9F8);
  static const onAccent = Color(0xFF04131F);

  static const green = Color(0xFF34D399);
  static const amber = Color(0xFFFBBF24);
  static const red = Color(0xFFFB7185);
  static const redSoft = Color(0xFFFDA4AF);
  static const purple = Color(0xFFA78BFA);
  static const purpleSoft = Color(0xFFC4B5FD);
  static const slate = Color(0xFF94A3B8);

  /// Colour of a score: good, fair, low.
  static Color score(int value) => value >= 80
      ? green
      : value >= 70
      ? sky
      : amber;
}

abstract final class AppFonts {
  static const latin = 'Inter';
  static const arabic = 'NotoSansArabic';
  static const mono = 'JetBrainsMono';
}

abstract final class AppTheme {
  /// Arabic letters join, so they never get letter spacing.
  static bool isArabic = false;

  static ThemeData dark({bool arabic = false}) {
    isArabic = arabic;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: arabic ? AppFonts.arabic : AppFonts.latin,
      fontFamilyFallback: const [AppFonts.latin, AppFonts.arabic],
      scaffoldBackgroundColor: AppColors.background,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values)
            p: const DepthTransitionsBuilder(),
        },
      ),
      splashFactory: NoSplash.splashFactory,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.sky,
        onPrimary: AppColors.onAccent,
        secondary: AppColors.green,
        surface: AppColors.sheet,
        onSurface: AppColors.text,
        error: AppColors.red,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.sky,
        selectionColor: Color(0x4038BDF8),
        selectionHandleColor: AppColors.sky,
      ),
    );
  }
}
