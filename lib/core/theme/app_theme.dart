import 'package:material_ui/material_ui.dart';

/// Savings-circle identity colors (Rule 31): sand, terracotta, saffron, plum.
class AppColors {
  static const Color sand = Color(0xFFFFF4E6);
  static const Color terracotta = Color(0xFFD9593D);
  static const Color saffron = Color(0xFFF2A93B);
  static const Color plum = Color(0xFF4A2C4A);
  static const Color plumSoft = Color(0xFF6A4E63);
  static const Color clay = Color(0xFF241619);
  static const Color sandInk = Color(0xFFFFF4E6);
}

/// App-wide Material 3 theme. All colors and text styles come from here,
/// never hardcoded inline (RoidNet standard).
ThemeData appTheme(Brightness brightness, Color seedColor,
    {bool arabic = false}) {
  final light = brightness == Brightness.light;
  var scheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: brightness,
  );
  scheme = light
      ? scheme.copyWith(
          onSurface: AppColors.plum,
          onSurfaceVariant: AppColors.plumSoft,
          secondary: AppColors.saffron,
          onSecondary: AppColors.plum,
        )
      : scheme.copyWith(
          surface: AppColors.clay,
          onSurface: AppColors.sandInk,
          secondary: AppColors.saffron,
          onSecondary: AppColors.clay,
        );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  // Nunito for Latin, Tajawal (Cairo fallback) for Arabic.
  final textTheme = base.textTheme.apply(
    fontFamily: arabic ? 'Tajawal' : 'Nunito',
    fontFamilyFallback:
        arabic ? const ['Cairo', 'Almarai'] : const ['Tajawal', 'Cairo'],
  );

  return base.copyWith(
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    scaffoldBackgroundColor: light ? AppColors.sand : AppColors.clay,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surfaceTint,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      contentPadding:
          const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
      isDense: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStatePropertyAll(
        textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
  );
}
