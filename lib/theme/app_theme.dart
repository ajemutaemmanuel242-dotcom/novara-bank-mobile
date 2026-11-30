import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF0B1F3A);
  static const navyDeep = Color(0xFF07152A);
  static const gold = Color(0xFFC9A24D);

  static const lightBg = Color(0xFFF5F7FB);
  static const lightSurface = Colors.white;
  static const lightBorder = Color(0xFFE6EAF0);

  static const darkBg = Color(0xFF070E1A);
  static const darkSurface = Color(0xFF111B2C);
  static const darkBorder = Color(0xFF1E2A3F);

  static const textMuted = Color(0xFF6B7280);

  static const cardGradient = LinearGradient(
    colors: [Color(0xFF12284A), Color(0xFF07152A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? AppColors.gold : AppColors.navy,
      onPrimary: isDark ? AppColors.navyDeep : Colors.white,
      secondary: AppColors.gold,
      onSecondary: AppColors.navyDeep,
      error: const Color(0xFFD64545),
      onError: Colors.white,
      surface: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      onSurface: isDark ? Colors.white : AppColors.navy,
      outline: isDark ? AppColors.darkBorder : AppColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      dividerColor: scheme.outline,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surface,
        selectedItemColor: isDark ? AppColors.gold : AppColors.navy,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.gold
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.navyDeep
                : scheme.onSurface,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
        ),
      ),
    );
  }
}