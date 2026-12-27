import 'package:flutter/material.dart';

class BloodCastColors {
  BloodCastColors._();

  // Signature crimson / blood accent
  static const Color crimson = Color(0xFFE11D48);
  static const Color crimsonBright = Color(0xFFF43F5E);
  static const Color crimsonDeep = Color(0xFF9F1239);
  static const Color crimsonSoft = Color(0x26E11D48);

  // Dark surfaces (obsidian layered depth)
  static const Color bgDark = Color(0xFF0B0B0F);
  static const Color sidebarDark = Color(0xFF101016);
  static const Color surfaceDark = Color(0xFF15151C);
  static const Color surfaceElevatedDark = Color(0xFF1C1C26);
  static const Color borderDark = Color(0xFF262633);
  static const Color textPrimaryDark = Color(0xFFF4F4F7);
  static const Color textSecondaryDark = Color(0xFF9B9BAE);
  static const Color textMutedDark = Color(0xFF6B6B7E);

  // Light surfaces
  static const Color bgLight = Color(0xFFF6F6F9);
  static const Color sidebarLight = Color(0xFFEEEEF4);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceElevatedLight = Color(0xFFF2F2F7);
  static const Color borderLight = Color(0xFFE2E2EC);
  static const Color textPrimaryLight = Color(0xFF121218);
  static const Color textSecondaryLight = Color(0xFF56566A);
  static const Color textMutedLight = Color(0xFF8A8A9E);
}

class BloodCastTheme {
  BloodCastTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: BloodCastColors.crimson,
      onPrimary: Colors.white,
      primaryContainer: BloodCastColors.crimsonDeep,
      onPrimaryContainer: Color(0xFFFFE4E6),
      secondary: BloodCastColors.crimsonBright,
      onSecondary: Colors.white,
      surface: BloodCastColors.surfaceDark,
      onSurface: BloodCastColors.textPrimaryDark,
      surfaceContainerHighest: BloodCastColors.surfaceElevatedDark,
      outline: BloodCastColors.borderDark,
      error: Color(0xFFFB7185),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: BloodCastColors.bgDark,
      canvasColor: BloodCastColors.sidebarDark,
      dividerColor: BloodCastColors.borderDark,
      dividerTheme: const DividerThemeData(
        color: BloodCastColors.borderDark,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: BloodCastColors.surfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: BloodCastColors.borderDark),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: BloodCastColors.surfaceElevatedDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BloodCastColors.borderDark),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BloodCastColors.surfaceElevatedDark,
        hintStyle: const TextStyle(color: BloodCastColors.textMutedDark),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: BloodCastColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: BloodCastColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: BloodCastColors.crimson, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: BloodCastColors.crimson,
        inactiveTrackColor: BloodCastColors.borderDark,
        thumbColor: BloodCastColors.crimsonBright,
        overlayColor: BloodCastColors.crimsonSoft,
        trackHeight: 3.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: const Color(0xFF252534),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: BloodCastColors.borderDark),
        ),
        textStyle: const TextStyle(
          color: BloodCastColors.textPrimaryDark,
          fontSize: 12,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BloodCastColors.surfaceElevatedDark,
        contentTextStyle: const TextStyle(color: BloodCastColors.textPrimaryDark),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: BloodCastColors.borderDark),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(const Color(0xFF343446)),
        radius: const Radius.circular(6),
        thickness: WidgetStateProperty.all(6),
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: BloodCastColors.crimson,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFFE4E6),
      onPrimaryContainer: BloodCastColors.crimsonDeep,
      secondary: BloodCastColors.crimsonBright,
      onSecondary: Colors.white,
      surface: BloodCastColors.surfaceLight,
      onSurface: BloodCastColors.textPrimaryLight,
      surfaceContainerHighest: BloodCastColors.surfaceElevatedLight,
      outline: BloodCastColors.borderLight,
      error: Color(0xFFBE123C),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: BloodCastColors.bgLight,
      canvasColor: BloodCastColors.sidebarLight,
      dividerColor: BloodCastColors.borderLight,
      dividerTheme: const DividerThemeData(
        color: BloodCastColors.borderLight,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: BloodCastColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: BloodCastColors.borderLight),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: BloodCastColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BloodCastColors.borderLight),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BloodCastColors.surfaceElevatedLight,
        hintStyle: const TextStyle(color: BloodCastColors.textMutedLight),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: BloodCastColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: BloodCastColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: BloodCastColors.crimson, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: BloodCastColors.crimson,
        inactiveTrackColor: BloodCastColors.borderLight,
        thumbColor: BloodCastColors.crimson,
        overlayColor: BloodCastColors.crimsonSoft,
        trackHeight: 3.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
    );
  }
}
