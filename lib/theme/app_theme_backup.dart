import 'package:flutter/material.dart';

// สีของแอป CARE+ Senior: โทนมินิมอล ขาว ดำ เทา
// สีสันใช้เฉพาะ "ไอคอน" เท่านั้น ให้ผู้สูงอายุแยกเมนูได้ด้วยสีไอคอน
class AppColors {
  // สีพื้นฐานของระบบ (ขาว ดำ เทา)
  static const Color primary = Color(0xFF1A1A1A); // ดำ: ปุ่มหลัก
  static const Color primaryDark = Color(0xFF000000);
  static const Color background = Color(0xFFF7F7F7); // เทาอ่อนมาก
  static const Color border = Color(0xFFE2E2E2); // เส้นขอบการ์ดสีเทา
  static const Color iconBg = Color(0xFFE2E2E2); // พื้นวงกลมหลังไอคอน
  static const Color textDark = Color(0xFF1A1A1A);
  static const Color textMuted = Color(0xFF6E6E6E);

  // สีของไอคอน (ใช้สีเดิม)
  static const Color elder = Color(0xFF1F7A6C);
  static const Color elderDark = Color(0xFF14574D);
  static const Color caregiver = Color(0xFF3B5BA9);
  static const Color medication = Color(0xFF1F7A6C);
  static const Color health = Color(0xFFC0392B);
  static const Color appointment = Color(0xFF3B5BA9);
  static const Color activity = Color(0xFFB9770E);

  // พื้นอ่อนเดิม เปลี่ยนเป็นเทาอ่อน ให้เข้ากับโทนมินิมอล
  static const Color elderLight = iconBg;
  static const Color caregiverLight = iconBg;

  // สีเตือน (ส้ม) และแจ้งข้อผิดพลาด (แดง) ใช้กับไอคอนเตือนและแถบแจ้งเตือน
  static const Color warning = Color(0xFFE65100);
  static const Color danger = Color(0xFFC62828);
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      // ตัวอักษรใหญ่กว่าปกติ เพื่อให้ผู้สูงอายุอ่านง่าย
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
        bodyLarge: TextStyle(fontSize: 20, color: AppColors.textDark),
        bodyMedium: TextStyle(fontSize: 18, color: AppColors.textMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          // ปุ่มทั้งแอปใช้สีเขียวเดิม
          backgroundColor: AppColors.elder,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(60),
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.elder),
      ),
      dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    );
  }
}
