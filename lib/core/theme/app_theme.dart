import 'package:material_ui/material_ui.dart';

class AppColors {
  const AppColors._();

  static const Color bgLeft = Color(0xFF060B14);
  static const Color bgRight = Color(0xFF070B12);
  static const Color bgRadialCenter = Color(0xFF0A1526);
  static const Color bgRadialMid = Color(0xFF070E1A);
  static const Color bgRadialEdge = Color(0xFF050A12);

  static const Color surfaceInput = Color(0xFF0B111D);
  static const Color surfaceInputFill = Color(0x0AFFFFFF); // rgba(255,255,255,0.04)
  static const Color surfaceInputFocus = Color(0x0F38BDF8); // rgba(56,189,248,0.06)
  static const Color surfaceCard = Color(0xE60B111D);

  static const Color borderSubtle = Color(0x2494A3B8);
  static const Color borderInput = Color(0x2E94A3B8);
  static const Color borderFocus = Color(0xB338BDF8);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textBright = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF7C8EA6);
  static const Color textDim = Color(0xFF54647A);
  static const Color textPlaceholder = Color(0xFF4F6077);

  static const Color accentSky = Color(0xFF38BDF8);
  static const Color accentSkyLight = Color(0xFF7DD3FC);
  static const Color accentSkyPale = Color(0xFFBAE6FD);
  static const Color accentSkyButtonTop = Color(0xFF52C8FB);
  static const Color accentSkyButtonBottom = Color(0xFF2AA7E6);
  static const Color accentSkyLink = Color(0xFF4DB8F8);
  static const Color onAccent = Color(0xFF04111F);

  static const Color accentEmerald = Color(0xFF34D399);
  static const Color accentAmber = Color(0xFFF59E0B);

  static const Color feedbackInfoBg = Color(0x1438BDF8);
  static const Color feedbackInfoText = Color(0xFFBAE6FD);
  static const Color feedbackErrorBg = Color(0x17F87171);
  static const Color feedbackErrorText = Color(0xFFFECACA);
}

class AppTheme {
  const AppTheme._();

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bgRight,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accentSky,
        onPrimary: AppColors.onAccent,
        secondary: AppColors.accentEmerald,
        surface: AppColors.surfaceInput,
        onSurface: AppColors.textPrimary,
        error: Color(0xFFF87171),
        onError: Color(0xFF2B0A0A),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.accentSky,
        selectionColor: Color(0x4038BDF8),
        selectionHandleColor: AppColors.accentSky,
      ),
    );
  }
}
