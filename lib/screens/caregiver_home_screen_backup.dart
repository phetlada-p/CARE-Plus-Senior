import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../models/appointment.dart';
import '../models/medication.dart';
import '../models/patient.dart';
import '../models/reading.dart';
import '../services/elder_api.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import '../utils/thai_format.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';
import 'elder_setup_screen.dart';

// โหมดผู้ดูแล: ยังไม่ได้ตั้งค่าเครื่อง → หน้าตั้งค่า, ตั้งแล้ว → หน้าสรุปวันนี้ของผู้สูงอายุ
class CaregiverHomeScreen extends StatefulWidget {
  final ElderApi api;
  final LocalStore store;

  const CaregiverHomeScreen({
    super.key,
    required this.api,
    required this.store,
  });

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  bool _checkingElder = true;
  Patient? _elder;

  bool _loading = true;
  Object? _error;
  List<Medication> _meds = [];
  Reading? _latestReading;
  List<Appointment> _appointments = [];
  List<Activity> _joinedActivities = [];

  @override
  void initState() {
    super.initState();
    _start();
  }

  // อ่านว่าเครื่องนี้ตั้งไว้ให้ใคร แล้วโหลดสรุปของคนนั้น
  Future<void> _start() async {
    final elder = await widget.store.loadElder();
    if (!mounted) return;
    setState(() {
      _elder = elder;
      _checkingElder = false;
    });
    if (elder != null) await _loadSummary();
  }

  Future<void> _loadSummary() async {
    final elder = _elder!;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // ดึงทุกชุดข้อมูลพร้อมกัน จะได้ไม่ต้องรอทีละอัน
      final results = await Future.wait<Object>([
        widget.api.fetchMedications(elder.id),
        widget.api.fetchReadings(elder.id),
        widget.api.fetchAppointments(elder.id),
        widget.api.fetchActivities(community: elder.community),
        widget.store.loadJoinedActivities(elder.id),
      ]);
      final readings = results[1] as List<Reading>;
      final activities = results[3] as List<Activity>;
      final joinedIds = results[4] as Set<String>;
      if (!mounted) return;
      setState(() {
        _meds = results[0] as List<Medication>;
        _latestReading = readings.isEmpty ? null : readings.first;
        _appointments = results[2] as List<Appointment>;
        _joinedActivities = activities
            .where((a) => joinedIds.contains(a.id))
            .toList();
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

  Future<void> _changeElder() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ElderSetupScreen(api: widget.api, store: widget.store),
      ),
    );
    // กลับมาแล้วอาจเปลี่ยนคนไปแล้ว อ่านใหม่
    if (mounted) await _start();
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingElder) return const Scaffold(body: LoadingView());

    // ยังไม่ได้ตั้งค่าเครื่อง: ให้เลือกผู้สูงอายุก่อน เลือกเสร็จค่อยมาหน้าสรุป
    if (_elder == null) {
      return ElderSetupScreen(
        api: widget.api,
        store: widget.store,
        onDone: _start,
      );
    }

    return Scaffold(
      appBar: CareAppBar(
        title: 'โหมดผู้ดูแล',
        showRefresh: true,
        onRefresh: _loading ? null : _loadSummary,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView(message: 'กำลังโหลดสรุป...');
    if (_error != null) {
      return MessageView.error(_error!, onRetry: _loadSummary);
    }

    final elder = _elder!;
    final now = DateTime.now();
    final nextAppointment = _appointments
        .where((a) => a.daysFrom(now) >= 0)
        .firstOrNull;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: RefreshIndicator(
          onRefresh: _loadSummary,
          child: ListView(
            // แยกตำแหน่งเลื่อนจอตามผู้สูงอายุ เปลี่ยนคนแล้วเริ่มจากบนสุด
            key: PageStorageKey('caregiver-summary-${elder.id}'),
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'สรุปวันนี้ของคุณ${elder.fullName}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                thaiDate(now),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              _Section(
                icon: Icons.medication_rounded,
                title: 'ยาวันนี้',
                color: AppColors.medication,
                children: _meds.isEmpty
                    ? [const _Muted('ไม่มีรายการยา')]
                    : [for (final m in _meds) _MedRow(med: m, now: now)],
              ),
              _Section(
                icon: Icons.monitor_heart_rounded,
                title: 'ความดันล่าสุด',
                color: AppColors.health,
                children: [
                  if (_latestReading == null)
                    const _Muted('ยังไม่มีบันทึก')
                  else ...[
                    // ตัวเลขความดันสีแดง ส่วนหน่วยและชีพจรสีปกติ
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                        children: [
                          TextSpan(
                            text:
                                '${_latestReading!.systolic}/${_latestReading!.diastolic}',
                            style: const TextStyle(color: AppColors.danger),
                          ),
                          TextSpan(
                            text:
                                ' mmHg'
                                '${_latestReading!.pulse == null ? '' : ' · ชีพจร ${_latestReading!.pulse}'}',
                          ),
                        ],
                      ),
                    ),
                    _Muted(
                      'วัดเมื่อ ${thaiShortDate(_latestReading!.recordedAt)} '
                      '${thaiTime(_latestReading!.recordedAt)}',
                    ),
                  ],
                ],
              ),
              _Section(
                icon: Icons.event_available_rounded,
                title: 'นัดหมอครั้งถัดไป',
                color: AppColors.appointment,
                children: [
                  if (nextAppointment == null)
                    const _Muted('ไม่มีนัด')
                  else ...[
                    Text(
                      nextAppointment.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // เรียงทีละบรรทัด: วัน / เวลา / แผนก / สถานที่
                    _IconLine(
                      icon: Icons.calendar_today_rounded,
                      text: thaiShortDate(nextAppointment.startsAt),
                    ),
                    _IconLine(
                      icon: Icons.schedule_rounded,
                      text: nextAppointment.endsAt == null
                          ? 'เวลา ${thaiTime(nextAppointment.startsAt)}'
                          : 'เวลา ${thaiTime(nextAppointment.startsAt).replaceAll(' น.', '')}'
                                ' – ${thaiTime(nextAppointment.endsAt!)}',
                    ),
                    if (nextAppointment.department != null)
                      _IconLine(
                        icon: Icons.local_hospital_rounded,
                        text: 'แผนก${nextAppointment.department}',
                      ),
                    if (nextAppointment.place != null)
                      _IconLine(
                        icon: Icons.place_rounded,
                        text: nextAppointment.place!,
                      ),
                  ],
                ],
              ),
              _Section(
                icon: Icons.directions_walk_rounded,
                title: 'กิจกรรมที่สมัครไว้',
                color: AppColors.activity,
                children: _joinedActivities.isEmpty
                    ? [const _Muted('ยังไม่ได้สมัครกิจกรรม')]
                    : [
                        for (final a in _joinedActivities)
                          Text(
                            '${a.name} · ${thaiShortDate(a.startsAt)}',
                            style: const TextStyle(fontSize: 18),
                          ),
                      ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _changeElder,
                icon: const Icon(Icons.manage_accounts_rounded),
                label: const Text(
                  'เปลี่ยนผู้สูงอายุของเครื่องนี้',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// การ์ดหัวข้อ 1 เรื่อง เช่น ยาวันนี้ / ความดันล่าสุด
class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final List<Widget> children;

  const _Section({
    required this.icon,
    required this.title,
    required this.color,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

// ยา 1 รายการ: บรรทัดแรก = ชื่อยา, บรรทัดสอง = กินแล้วหรือยัง
// กินแล้ว = สีเขียว พร้อมเวลาที่กิน / ยังไม่กิน = สีแดง
class _MedRow extends StatelessWidget {
  final Medication med;
  final DateTime now;
  const _MedRow({required this.med, required this.now});

  @override
  Widget build(BuildContext context) {
    final taken = med.takenOn(now);
    final status = taken
        ? 'กินยาแล้ว ${thaiTime(med.lastTakenAt!)}'
        : 'ยังไม่กินยา';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            med.label,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          Text(
            status,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: taken ? AppColors.elder : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}

// 1 บรรทัดในการ์ดนัดหมอ: ไอคอน + ข้อความ
class _IconLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _IconLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 18, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _Muted extends StatelessWidget {
  final String text;
  const _Muted(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, color: AppColors.textMuted),
    );
  }
}
