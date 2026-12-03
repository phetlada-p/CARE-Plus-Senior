import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// สีแดงของเครื่องหมาย + ในชื่อแอป
const Color _plusRed = Color(0xFFE53935);

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  // ส่วนบน: โลโก้ ชื่อแอป และไอคอนฟีเจอร์ อยู่กลางพื้นที่ที่เหลือ
                  // เลื่อนได้ถ้าตัวอักษรใหญ่จนล้น
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Logo
                                  Container(
                                    width: 150,
                                    height: 150,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.12,
                                          ),
                                          blurRadius: 30,
                                          offset: const Offset(0, 12),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 112,
                                        height: 112,
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Color(0xFF69A9C8),
                                              AppColors.primary,
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.favorite_rounded,
                                          color: Colors.white,
                                          size: 62,
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 34),

                                  // เครื่องหมาย + เป็นสีแดง
                                  const Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(text: 'CARE'),
                                        TextSpan(
                                          text: '+',
                                          style: TextStyle(color: _plusRed),
                                        ),
                                        TextSpan(text: ' Senior'),
                                      ],
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                      letterSpacing: 0.3,
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  const Text(
                                    'ใส่ใจสุขภาพ ดูแลทุกวัน',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),

                                  const SizedBox(height: 44),

                                  // Feature highlights
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 18,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        Expanded(
                                          child: _FeatureItem(
                                            icon:
                                                Icons.favorite_outline_rounded,
                                            label: 'สุขภาพ',
                                          ),
                                        ),
                                        Expanded(
                                          child: _FeatureItem(
                                            icon: Icons.medication_outlined,
                                            label: 'ยา',
                                          ),
                                        ),
                                        Expanded(
                                          child: _FeatureItem(
                                            icon: Icons.calendar_month_rounded,
                                            label: 'นัดหมาย',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ส่วนล่าง: ปุ่มอยู่ติดด้านล่างจอ ให้นิ้วโป้งกดได้ง่าย
                  SizedBox(
                    width: double.infinity,
                    height: 74, // เดิม 62 เพิ่มขึ้น 20%
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/mode');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Flexible: ตัวอักษรใหญ่ขึ้นก็ไม่ล้นปุ่ม
                          Flexible(
                            child: Text(
                              'เริ่มต้นใช้งาน',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Icon(Icons.arrow_forward_rounded),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  const Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'CARE'),
                        TextSpan(
                          text: '+',
                          style: TextStyle(color: _plusRed),
                        ),
                        TextSpan(text: ' Senior • ดูแลด้วยความใส่ใจ'),
                      ],
                    ),
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 30, color: AppColors.primary),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}
