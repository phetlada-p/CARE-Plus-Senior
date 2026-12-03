import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/care_app_bar.dart';

// โหมดการใช้งานของแอป
enum AppMode { elder, caregiver }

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
      appBar: const CareAppBar(title: 'เลือกโหมดการใช้งาน'),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 12),

                          const Text(
                            'ยินดีต้อนรับสู่ CARE+ Senior',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),

                          const SizedBox(height: 10),

                          const Text(
                            'กรุณาเลือกโหมดที่ตรงกับการใช้งานของคุณ',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              color: AppColors.textMuted,
                              height: 1.5,
                            ),
                          ),

                          const SizedBox(height: 28),

                          _ModeCard(
                            icon: Icons.elderly_rounded,
                            title: 'ผู้สูงอายุ',
                            description:
                                'ตรวจสอบสุขภาพ การใช้ยา และกิจกรรมประจำวัน',
                            color: AppColors.elder,
                            lightColor: AppColors.elderLight,
                            tall: true, // หน้าตาเหมือนปุ่มผู้ดูแล แต่สูงกว่า
                            onTap: () => _onSelect(context, AppMode.elder),
                          ),

                          const SizedBox(height: 20),

                          _ModeCard(
                            icon: Icons.volunteer_activism_rounded,
                            title: 'ผู้ดูแล',
                            description:
                                'ติดตามข้อมูลสุขภาพและช่วยดูแลคนที่คุณรัก',
                            color: AppColors.caregiver,
                            lightColor: AppColors.caregiverLight,
                            onTap: () => _onSelect(context, AppMode.caregiver),
                          ),

                          const SizedBox(height: 28),

                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.favorite_rounded,
                                color: AppColors.health,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              // Flexible: ตัวอักษรใหญ่ขึ้นก็ไม่ล้นจอ
                              Flexible(
                                child: Text(
                                  'ดูแลด้วยความใส่ใจในทุกวัน',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final Color lightColor;
  final VoidCallback onTap;
  final bool tall; // true = สูงกว่าปกติ (หน้าตาเหมือนกัน แค่เพิ่มความสูง)

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.lightColor,
    required this.onTap,
    this.tall = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          constraints: BoxConstraints(minHeight: tall ? 170 : 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border, width: 1.3),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: lightColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 32, color: color),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        // ปุ่มสูง (ผู้สูงอายุ): ตัวหนังสือใหญ่ขึ้น 30% (20 → 26, 14 → 18)
                        fontSize: tall ? 26 : 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      description,
                      style: TextStyle(
                        fontSize: tall ? 18 : 14,
                        height: 1.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Icon(Icons.arrow_forward_ios_rounded, color: color, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
