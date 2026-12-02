
import 'package:flutter/material.dart';

// ==========================================
// CARE+ SENIOR - MODERN HEALTHCARE THEME
// ==========================================

class AppColors {
  // Main colors
  static const Color primary = Color(0xFF39799B);
  static const Color primaryDark = Color(0xFF243B53);
  static const Color background = Color(0xFFF4F8FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2EDF3);

  // Text
  static const Color textDark = Color(0xFF243B53);
  static const Color textMuted = Color(0xFF718096);

  // Healthcare colors
  static const Color elder = Color(0xFF39799B);
  static const Color elderDark = Color(0xFF243B53);
  static const Color elderLight = Color(0xFFEAF4FA);

  static const Color caregiver = Color(0xFF5279A8);
  static const Color caregiverLight = Color(0xFFEDF2FA);

  static const Color medication = Color(0xFF299B83);
  static const Color health = Color(0xFFE27676);
  static const Color appointment = Color(0xFF6689C7);
  static const Color activity = Color(0xFFD69A45);

  // Icon backgrounds
  static const Color iconBg = Color(0xFFEAF4FA);

  // Alerts
  static const Color warning = Color(0xFFE89A42);
  static const Color danger = Color(0xFFE65B5B);
  static const Color sos = Color(0xFFE53945);
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,

      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.elder,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),

      scaffoldBackgroundColor: AppColors.background,

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
      ),

      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
        titleLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
        titleMedium: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
        bodyLarge: TextStyle(
          fontSize: 20,
          color: AppColors.textDark,
        ),
        bodyMedium: TextStyle(
          fontSize: 18,
          color: AppColors.textMuted,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(
            color: AppColors.border,
            width: 1,
          ),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(60),
          textStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 2,
          ),
        ),
      ),

      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(22),
          ),
        ),
      ),
    );
  }
}
