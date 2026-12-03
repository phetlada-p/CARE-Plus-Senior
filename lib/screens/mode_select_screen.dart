import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/care_app_bar.dart';

// สีแดงของเครื่องหมาย + ในชื่อแอป
const Color _plusRed = Color(0xFFE53935);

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
                // IntrinsicHeight: ให้ Expanded ด้านล่างแบ่งพื้นที่ว่างได้
                // และเลื่อนได้ถ้าตัวอักษรใหญ่จนล้นจอ
                child: IntrinsicHeight(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ส่วนบน: ข้อความต้อนรับ อยู่กึ่งกลางระหว่าง
                            // หัวข้อ "เลือกโหมดการใช้งาน" กับปุ่มผู้สูงอายุ
                            Expanded(
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // เครื่องหมาย + เป็นสีแดง
                                    const Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'ยินดีต้อนรับสู่ CARE',
                                          ),
                                          TextSpan(
                                            text: '+',
                                            style: TextStyle(color: _plusRed),
                                          ),
                                          TextSpan(text: ' Senior'),
                                        ],
                                      ),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textDark,
                                      ),
                                    ),

                                    SizedBox(height: 10),

                                    Text(
                                      'กรุณาเลือกโหมดที่ตรงกับการใช้งานของคุณ',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 17,
                                        color: AppColors.textMuted,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            _ModeCard(
                              icon: Icons.elderly_rounded,
                              title: 'ผู้สูงอายุ',
                              description:
                                  'ตรวจสอบสุขภาพ การใช้ยา และกิจกรรมประจำวัน',
                              color: AppColors.elder,
                              lightColor: AppColors.elderLight,
                              tall:
                                  true, // พื้นที่กดใหญ่ ขนาดเท่ากันทั้ง 2 ปุ่ม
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
                              tall:
                                  true, // พื้นที่กดใหญ่ ขนาดเท่ากันทั้ง 2 ปุ่ม
                              onTap: () =>
                                  _onSelect(context, AppMode.caregiver),
                            ),

                            // ส่วนล่าง: ข้อความ "ดูแล..." อยู่ใต้สุดของจอ
                            const Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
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
                              ),
                            ),
                          ],
                        ),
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
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: lightColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, size: 38, color: color),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        // ตัวหนังสือของทั้ง 2 ปุ่ม ใหญ่ขึ้นอีก 20%
                        // ผู้สูงอายุ (tall): 26 → 31, ผู้ดูแล: 20 → 24
                        fontSize: tall ? 31 : 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      description,
                      style: TextStyle(
                        // ผู้สูงอายุ (tall): 18 → 22, ผู้ดูแล: 14 → 17
                        fontSize: tall ? 22 : 17,
                        height: 1.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Icon(Icons.arrow_forward_ios_rounded, color: color, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
