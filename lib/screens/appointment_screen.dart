import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../models/patient.dart';
import '../services/elder_api.dart';
import '../theme/app_theme.dart';
import '../utils/thai_format.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';

// หน้า "นัดหมายแพทย์": ดูนัดของตัวเอง ว่าไปวันไหน กี่โมง ที่ไหน ต้องเตรียมอะไร
class AppointmentScreen extends StatefulWidget {
  final ElderApi api;
  final Patient patient;

  const AppointmentScreen({
    super.key,
    required this.api,
    required this.patient,
  });

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  bool _loading = true;
  Object? _error;
  List<Appointment> _appointments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.api.fetchAppointments(widget.patient.id);
      if (!mounted) return;
      setState(() {
        _appointments = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CareAppBar(title: 'นัดหมายแพทย์'),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView(message: 'กำลังโหลดนัดหมาย...');
    if (_error != null) return MessageView.error(_error!, onRetry: _load);
    if (_appointments.isEmpty) {
      return MessageView(
        icon: Icons.event_busy_rounded,
        title: 'ยังไม่มีนัดหมาย',
        buttonText: 'โหลดใหม่',
        onPressed: _load,
      );
    }

    final now = DateTime.now();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            // ลากลงโหลดใหม่ได้เสมอ แม้เนื้อหาสั้นไม่เต็มจอ
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            children: [
              // หน้านี้ตัวหนังสือใหญ่กว่าปกติ 20%
              Text(
                'นัดหมายของคุณ${widget.patient.firstName}',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontSize: 36),
              ),
              const SizedBox(height: 20),
              for (final a in _appointments)
                _AppointmentCard(appointment: a, daysLeft: a.daysFrom(now)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final int daysLeft;

  const _AppointmentCard({required this.appointment, required this.daysLeft});

  // ป้ายบอกว่าอีกกี่วันถึงนัด
  String get _badge {
    if (daysLeft < 0) return 'ผ่านไปแล้ว';
    if (daysLeft == 0) return 'วันนี้';
    if (daysLeft == 1) return 'พรุ่งนี้';
    return 'อีก $daysLeft วัน';
  }

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final past = daysLeft < 0;
    final time = a.endsAt == null
        ? thaiTime(a.startsAt)
        : '${thaiTime(a.startsAt).replaceAll(' น.', '')} – ${thaiTime(a.endsAt!)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ป้ายอีกกี่วัน: นัดที่ยังมาไม่ถึงใช้สีส้มเด่น ๆ / นัดที่ผ่านแล้วเป็นสีเทา
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: past ? AppColors.iconBg : AppColors.warning,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              _badge,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: past ? AppColors.textMuted : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            a.title,
            style: const TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.calendar_today_rounded,
            text: thaiDate(a.startsAt.toLocal()),
          ),
          _InfoRow(icon: Icons.schedule_rounded, text: 'เวลา $time'),
          if (a.department != null)
            _InfoRow(
              icon: Icons.local_hospital_rounded,
              text: 'แผนก${a.department}',
            ),
          if (a.place != null)
            _InfoRow(icon: Icons.place_rounded, text: a.place!),
          if (a.documents.isNotEmpty && !past) ...[
            // เว้นระยะให้หัวข้อ "สิ่งที่ต้องเตรียมไป" แยกจากรายละเอียดนัดชัด ๆ
            const SizedBox(height: 28),
            const Text(
              'สิ่งที่ต้องเตรียมไป',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            // บอกเป็นข้อ ๆ 1 2 3
            for (final (i, d) in a.documents.indexed)
              _NumberedRow(number: i + 1, text: d),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 31, color: AppColors.textDark),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 24))),
        ],
      ),
    );
  }
}

// รายการสิ่งที่ต้องเตรียม แบบมีเลขข้อ
class _NumberedRow extends StatelessWidget {
  final int number;
  final String text;

  const _NumberedRow({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$number.',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 24, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}
