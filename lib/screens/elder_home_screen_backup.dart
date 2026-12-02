import 'package:flutter/material.dart';

import '../models/patient.dart';
import '../services/elder_api.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import '../utils/thai_format.dart';
import '../widgets/care_app_bar.dart';
import 'activity_screen.dart';
import 'appointment_screen.dart';
import 'health_screen.dart';
import 'medication_screen.dart';

// หน้าหลักโหมดผู้สูงอายุ: คำทักทาย วันที่วันนี้ และปุ่มเมนูใหญ่ 4 ปุ่ม
class ElderHomeScreen extends StatelessWidget {
  final ElderApi api;
  final LocalStore store;
  final Patient patient;

  const ElderHomeScreen({
    super.key,
    required this.api,
    required this.store,
    required this.patient,
  });

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CareAppBar(title: 'โหมดผู้สูงอายุ'),
      body: SafeArea(
        // ปุ่มเมนู 4 ปุ่มยืดเต็มความสูงจอ แต่ถ้าจอเตี้ยหรือตัวอักษรใหญ่ก็เลื่อนดูได้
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
                          Text(
                            'สวัสดี คุณ${patient.fullName}',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            thaiDate(DateTime.now()),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 24),
                          // แต่ละปุ่มแบ่งพื้นที่ที่เหลือเท่า ๆ กัน
                          Expanded(
                            child: _MenuButton(
                              icon: Icons.medication_rounded,
                              title: 'ยาของฉัน',
                              color: AppColors.medication,
                              onTap: () => _open(
                                context,
                                MedicationScreen(api: api, patient: patient),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _MenuButton(
                              icon: Icons.monitor_heart_rounded,
                              title: 'บันทึกสุขภาพ',
                              color: AppColors.health,
                              onTap: () => _open(
                                context,
                                HealthScreen(api: api, patient: patient),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _MenuButton(
                              icon: Icons.event_available_rounded,
                              title: 'นัดหมายแพทย์',
                              color: AppColors.appointment,
                              onTap: () => _open(
                                context,
                                AppointmentScreen(api: api, patient: patient),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _MenuButton(
                              icon: Icons.directions_walk_rounded,
                              title: 'กิจกรรม',
                              color: AppColors.activity,
                              last: true,
                              onTap: () => _open(
                                context,
                                ActivityScreen(
                                  api: api,
                                  store: store,
                                  patient: patient,
                                ),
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
          ),
        ),
      ),
    );
  }
}

// ปุ่มเมนูใหญ่ กดได้ทั้งแถบ
class _MenuButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;
  final bool last; // ปุ่มสุดท้ายไม่ต้องเว้นที่ด้านล่าง

  const _MenuButton({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 54, color: color),
                ),
                const SizedBox(width: 18),
                // ชื่อเมนูอยู่กลางพื้นที่ที่เหลือ / จอแคบ: ย่อลงนิดหน่อยให้อยู่บรรทัดเดียว
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
