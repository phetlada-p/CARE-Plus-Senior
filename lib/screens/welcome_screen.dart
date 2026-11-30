import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// หน้าเริ่มต้น: แสดงโลโก้ ชื่อแอป และปุ่มเริ่มต้นใช้งาน
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // LayoutBuilder + SingleChildScrollView: จอเล็กหรือตั้งตัวอักษรใหญ่ ก็เลื่อนดูได้ ไม่ล้นจอ
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Center(
                  child: ConstrainedBox(
                    // จำกัดความกว้าง เวลาเปิดบนจอใหญ่ (Chrome) จะได้ไม่ยืดเต็มจอ
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Spacer(),
                          const _AppLogo(),
                          const SizedBox(height: 28),
                          const Text(
                            'CARE+ Senior',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: AppColors.medication,
                            ),
                          ),
                          const Spacer(),
                          // ปุ่มสีเขียวเดิม กว้างพอดีกับข้อความ (ไม่ยืดเต็มจอ)
                          Center(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(220, 60),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 40,
                                ),
                              ),
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/mode'),
                              child: const Text('เริ่มต้นใช้งาน'),
                            ),
                          ),
                          const SizedBox(height: 12),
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

// โลโก้วงกลม ไอคอนหัวใจ
class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 130,
      height: 130,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.elder, AppColors.elderDark],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.elder.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(Icons.favorite_rounded, size: 68, color: Colors.white),
    );
  }
}
