import 'package:flutter/material.dart';

/// Chronicle brand colors - "Dusk to Dawn" theme.
/// A unique gradient identity that moves through night to sunrise,
/// tying visually into the app's Time Capsule concept (the passage of time).
class AppColors {
  // Gradient stops
  static const Color midnightIndigo = Color(0xFF12082B);
  static const Color twilightViolet = Color(0xFF3B1E5E);
  static const Color duskyRose = Color(0xFF8C3F6B);
  static const Color emberAmber = Color(0xFFFF9B54);

  // Sent bubble gradient
  static const Color bubbleStart = Color(0xFF5B2A73);
  static const Color bubbleEnd = Color(0xFFD9633B);

  // Light mode
  static const Color lightBackground = Color(0xFFFDF6EC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFF0DCC4);
  static const Color receivedBubbleLight = Color(0xFFEFE7F5);
  static const Color textPrimaryLight = Color(0xFF3C2A52);
  static const Color textSecondaryLight = Color(0xFF8A7F94);

  // Dark mode
  static const Color darkBackground = Color(0xFF1A1428);
  static const Color darkSurface = Color(0xFF241B36);
  static const Color receivedBubbleDark = Color(0xFF2E2340);
  static const Color textPrimaryDark = Color(0xFFF3EAF8);
  static const Color textSecondaryDark = Color(0xFFB6A9C4);
}

class AppGradients {
  static const LinearGradient duskToDawn = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.midnightIndigo,
      AppColors.twilightViolet,
      AppColors.duskyRose,
      AppColors.emberAmber,
    ],
    stops: [0.0, 0.38, 0.66, 1.0],
  );

  static const LinearGradient sentBubble = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.bubbleStart, AppColors.bubbleEnd],
  );

  static const LinearGradient capsuleIcon = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.twilightViolet, AppColors.emberAmber],
  );
}

class AppTheme {
  static ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.lightBackground,
    fontFamily: 'Roboto',
    colorScheme: const ColorScheme.light(
      primary: AppColors.twilightViolet,
      secondary: AppColors.emberAmber,
      surface: AppColors.lightSurface,
      background: AppColors.lightBackground,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.midnightIndigo,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: AppColors.textPrimaryLight),
      bodyMedium: TextStyle(color: AppColors.textPrimaryLight),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.twilightViolet,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.lightSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.lightBorder),
      ),
    ),
  );

  static ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkBackground,
    fontFamily: 'Roboto',
    colorScheme: const ColorScheme.dark(
      primary: AppColors.emberAmber,
      secondary: AppColors.duskyRose,
      surface: AppColors.darkSurface,
      background: AppColors.darkBackground,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.midnightIndigo,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: AppColors.textPrimaryDark),
      bodyMedium: TextStyle(color: AppColors.textPrimaryDark),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.emberAmber,
        foregroundColor: AppColors.midnightIndigo,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.darkSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.darkBackground),
      ),
    ),
  );
}
