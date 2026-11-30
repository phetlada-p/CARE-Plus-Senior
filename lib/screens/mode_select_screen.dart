import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/care_app_bar.dart';

// โหมดการใช้งานของแอป
enum AppMode { elder, caregiver }

// หน้าเลือกโหมด: ผู้สูงอายุ หรือ ผู้ดูแล
class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key});

  void _onSelect(BuildContext context, AppMode mode) {
    Navigator.pushNamed(
      context,
      mode == AppMode.elder ? '/elder' : '/caregiver',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CareAppBar(title: 'คุณคือใคร?'),
      body: SafeArea(
        // แบบเดียวกับหน้าเริ่มต้น: การ์ดยืดเต็มจอ แต่ถ้าจอเตี้ยหรือตัวอักษรใหญ่ก็เลื่อนดูได้
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ผู้สูงอายุได้การ์ดใหญ่เต็มพื้นที่ ผู้ดูแลได้ปุ่มเล็กด้านล่าง
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.elderly_rounded,
                              title: 'ผู้สูงอายุ',
                              color: AppColors.elder,
                              lightColor: AppColors.elderLight,
                              onTap: () => _onSelect(context, AppMode.elder),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _ModeCard(
                            icon: Icons.volunteer_activism_rounded,
                            title: 'ผู้ดูแล',
                            color: AppColors.caregiver,
                            lightColor: AppColors.caregiverLight,
                            compact: true,
                            onTap: () => _onSelect(context, AppMode.caregiver),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// การ์ดตัวเลือกโหมด กดได้ทั้งการ์ด
// ปกติ: ไอคอนใหญ่อยู่บน ชื่อโหมดอยู่ล่าง / compact: แถวเล็ก ไอคอนซ้าย ชื่อขวา
class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final Color lightColor;
  final VoidCallback onTap;
  final bool compact;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.lightColor,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = compact
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: lightColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: color),
              ),
              const SizedBox(width: 12),
              // Flexible: ถ้าตั้งตัวอักษรใหญ่ ข้อความจะขึ้นบรรทัดใหม่แทนการล้นจอ
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: lightColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 120, color: color),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ],
          );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(compact ? 12 : 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: content,
        ),
      ),
    );
  }
}
