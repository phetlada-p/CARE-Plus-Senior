import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../models/appointment.dart';
import '../models/medication.dart';
import '../models/patient.dart';
import '../models/reading.dart';
import '../services/api_client.dart';
import '../services/elder_api.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import '../utils/thai_format.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';
import 'elder_setup_screen.dart';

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

  // _loading = กำลังโหลดทั้งหน้า (ครั้งแรก / ลากลงโหลดใหม่)
  // _error = ใช้เฉพาะตอนที่ "ทุกส่วน" โหลดไม่สำเร็จ (ไม่มีอะไรให้แสดงเลย)
  bool _loading = true;
  Object? _error;

  // ข้อมูลแต่ละส่วนโหลดแยกกัน: ส่วนไหนล้มเหลวก็แจ้งแค่ในการ์ดของส่วนนั้น
  // ส่วนที่โหลดได้แสดงตามปกติ
  _Part<List<Medication>> _meds = _Part.loading();
  _Part<Reading?> _reading = _Part.loading();
  _Part<List<Appointment>> _appointments = _Part.loading();
  _Part<List<Activity>> _activities = _Part.loading(); // เฉพาะที่สมัครไว้

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final elder = await widget.store.loadElder();

    if (!mounted) return;

    setState(() {
      _elder = elder;
      _checkingElder = false;
    });

    if (elder != null) {
      await _loadSummary();
    }
  }

  Future<void> _loadSummary() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // โหลด 4 ส่วนพร้อมกัน แต่ละส่วนจับ error ของตัวเอง ไม่ลากส่วนอื่นล้มไปด้วย
    final (meds, reading, appointments, activities) = await (
      _fetchMeds(),
      _fetchReading(),
      _fetchAppointments(),
      _fetchActivities(),
    ).wait;

    if (!mounted) return;

    setState(() {
      _meds = meds;
      _reading = reading;
      _appointments = appointments;
      _activities = activities;
      _loading = false;

      // ล้มเหลวทุกส่วน = ไม่มีอะไรให้แสดง ใช้หน้าแจ้งข้อผิดพลาดทั้งหน้า
      // (เช่น ไม่มีอินเทอร์เน็ต) ถ้ามีอย่างน้อย 1 ส่วนที่ได้ ก็แสดงหน้าตามปกติ
      if (meds.error != null &&
          reading.error != null &&
          appointments.error != null &&
          activities.error != null) {
        _error = meds.error;
      }
    });
  }

  Future<_Part<T>> _fetch<T>(Future<T> Function() run) async {
    try {
      return _Part.ok(await run());
    } catch (e) {
      return _Part.failed(e);
    }
  }

  Future<_Part<List<Medication>>> _fetchMeds() =>
      _fetch(() => widget.api.fetchMedications(_elder!.id));

  Future<_Part<Reading?>> _fetchReading() => _fetch<Reading?>(() async {
    final readings = await widget.api.fetchReadings(_elder!.id);
    return readings.isEmpty ? null : readings.first;
  });

  Future<_Part<List<Appointment>>> _fetchAppointments() =>
      _fetch(() => widget.api.fetchAppointments(_elder!.id));

  Future<_Part<List<Activity>>> _fetchActivities() => _fetch(() async {
    final elder = _elder!;
    final all = await widget.api.fetchActivities(community: elder.community);
    final joinedIds = await widget.store.loadJoinedActivities(elder.id);
    return all.where((a) => joinedIds.contains(a.id)).toList();
  });

  // กด "ลองใหม่" ในการ์ดที่ล้มเหลว: โหลดใหม่เฉพาะส่วนนั้น ส่วนอื่นไม่ถูกแตะ
  Future<void> _reloadPart<T>(
    Future<_Part<T>> Function() fetch,
    void Function(_Part<T>) assign,
  ) async {
    setState(() => assign(_Part<T>.loading()));
    final result = await fetch();
    if (!mounted) return;
    setState(() => assign(result));
  }

  Future<void> _changeElder() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ElderSetupScreen(api: widget.api, store: widget.store),
      ),
    );

    if (mounted) {
      await _start();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingElder) {
      return const Scaffold(body: LoadingView());
    }

    if (_elder == null) {
      return ElderSetupScreen(
        api: widget.api,
        store: widget.store,
        onDone: _start,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CareAppBar(title: 'โหมดผู้ดูแล'),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const LoadingView(message: 'กำลังโหลดข้อมูลสุขภาพ...');
    }

    if (_error != null) {
      return MessageView.error(_error!, onRetry: _loadSummary);
    }

    final elder = _elder!;
    final now = DateTime.now();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: RefreshIndicator(
          onRefresh: _loadSummary,
          child: ListView(
            // ลากลงโหลดใหม่ได้เสมอ (ไม่มีปุ่มโหลดใหม่ที่แถบด้านบนแล้ว)
            physics: const AlwaysScrollableScrollPhysics(),
            key: PageStorageKey('caregiver-summary-${elder.id}'),
            padding: const EdgeInsets.all(20),
            children: [
              _buildHeader(elder, now),

              const SizedBox(height: 22),

              _Section(
                icon: Icons.medication_rounded,
                title: 'การรับประทานยาวันนี้',
                subtitle: 'Medication',
                color: AppColors.medication,
                children: _partChildren(
                  _meds,
                  onRetry: () => _reloadPart(_fetchMeds, (p) => _meds = p),
                  build: (meds) => meds.isEmpty
                      ? [
                          const _EmptyContent(
                            text: 'ไม่มีรายการยา',
                            icon: Icons.medication_outlined,
                          ),
                        ]
                      : [for (final med in meds) _MedRow(med: med, now: now)],
                ),
              ),

              _Section(
                icon: Icons.monitor_heart_rounded,
                title: 'ข้อมูลสุขภาพล่าสุด',
                subtitle: 'Health Record',
                color: AppColors.health,
                children: _partChildren(
                  _reading,
                  onRetry: () =>
                      _reloadPart(_fetchReading, (p) => _reading = p),
                  build: (reading) => [
                    if (reading == null)
                      const _EmptyContent(
                        text: 'ยังไม่มีบันทึกข้อมูลสุขภาพ',
                        icon: Icons.favorite_border_rounded,
                      )
                    else
                      _buildReading(reading),
                  ],
                ),
              ),

              _Section(
                icon: Icons.event_available_rounded,
                title: 'นัดพบแพทย์ครั้งถัดไป',
                subtitle: 'Appointment',
                color: AppColors.appointment,
                children: _partChildren(
                  _appointments,
                  onRetry: () =>
                      _reloadPart(_fetchAppointments, (p) => _appointments = p),
                  build: (appointments) {
                    final next = appointments
                        .where((a) => a.daysFrom(now) >= 0)
                        .firstOrNull;
                    return [
                      if (next == null)
                        const _EmptyContent(
                          text: 'ไม่มีนัดหมายในขณะนี้',
                          icon: Icons.event_busy_rounded,
                        )
                      else
                        _buildAppointment(next),
                    ];
                  },
                ),
              ),

              _Section(
                icon: Icons.directions_walk_rounded,
                title: 'กิจกรรมที่สมัครไว้',
                subtitle: 'Activities',
                color: AppColors.activity,
                children: _partChildren(
                  _activities,
                  onRetry: () =>
                      _reloadPart(_fetchActivities, (p) => _activities = p),
                  build: (joined) => joined.isEmpty
                      ? [
                          const _EmptyContent(
                            text: 'ยังไม่ได้สมัครกิจกรรม',
                            icon: Icons.directions_walk_rounded,
                          ),
                        ]
                      : [
                          for (final activity in joined)
                            _ActivityRow(activity: activity),
                        ],
                ),
              ),

              const SizedBox(height: 8),

              OutlinedButton.icon(
                onPressed: _changeElder,
                icon: const Icon(Icons.manage_accounts_rounded),
                label: const Text('เปลี่ยนผู้สูงอายุของเครื่องนี้'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(56),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // เนื้อหาในการ์ดของแต่ละส่วน: กำลังโหลด / โหลดไม่สำเร็จ (พร้อมปุ่มลองใหม่ของส่วนนั้น)
  // / หรือข้อมูลปกติ
  List<Widget> _partChildren<T>(
    _Part<T> part, {
    required VoidCallback onRetry,
    required List<Widget> Function(T value) build,
  }) {
    if (part.isLoading) return const [_SectionLoading()];
    if (part.error != null) {
      return [_SectionError(error: part.error!, onRetry: onRetry)];
    }
    return build(part.value as T);
  }

  Widget _buildHeader(Patient elder, DateTime now) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF39799B), Color(0xFF243B53)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ภาพรวมสุขภาพประจำวัน',
            style: TextStyle(color: Colors.white70, fontSize: 17),
          ),
          const SizedBox(height: 10),
          Text(
            'คุณ${elder.fullName}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  thaiDate(now),
                  style: const TextStyle(color: Colors.white70, fontSize: 17),
                ),
              ),
            ],
          ),
          if (elder.community != null && elder.community!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: Colors.white70,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    elder.community!,
                    style: const TextStyle(color: Colors.white70, fontSize: 17),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ข้อมูลความดันล่าสุด: ไม่มีไอคอนหน้าตัวเลข เรียงข้อความ 3 บรรทัด
  Widget _buildReading(Reading reading) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ตัวเลขความดันสีแดง หน่วยสีปกติ
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${reading.systolic}/${reading.diastolic}',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.danger,
                  ),
                ),
                const TextSpan(
                  text: ' mmHg',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          if (reading.pulse != null) ...[
            const SizedBox(height: 4),
            Text(
              'ชีพจร ${reading.pulse} ครั้ง/นาที',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'บันทึกเมื่อ ${thaiShortDate(reading.recordedAt)} ${thaiTime(reading.recordedAt)}',
            style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointment(Appointment appointment) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF5FC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appointment.title,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          _IconLine(
            icon: Icons.calendar_today_rounded,
            text: thaiShortDate(appointment.startsAt),
          ),
          _IconLine(
            icon: Icons.schedule_rounded,
            text: appointment.endsAt == null
                ? 'เวลา ${thaiTime(appointment.startsAt)}'
                : 'เวลา ${thaiTime(appointment.startsAt).replaceAll(' น.', '')} – ${thaiTime(appointment.endsAt!)}',
          ),
          if (appointment.department != null)
            _IconLine(
              icon: Icons.local_hospital_rounded,
              text: 'แผนก${appointment.department}',
            ),
          if (appointment.place != null)
            _IconLine(icon: Icons.place_rounded, text: appointment.place!),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final List<Widget> children;

  const _Section({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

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

    final statusColor = taken ? const Color(0xFF299B83) : AppColors.danger;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med.label,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 16,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            taken ? Icons.check_circle_rounded : Icons.schedule_rounded,
            color: statusColor,
            size: 23,
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final Activity activity;

  const _ActivityRow({required this.activity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EA),
        borderRadius: BorderRadius.circular(14),
      ),
      // ไม่มีไอคอนหน้าชื่อ: ชื่อกิจกรรมบรรทัดบน วันที่บรรทัดล่าง ชิดซ้าย
      // เหมือนแถวยาและความดัน
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            activity.name,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            thaiShortDate(activity.startsAt),
            style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _IconLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: AppColors.primary),
          const SizedBox(width: 10),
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

// ผลโหลดของข้อมูล 1 ส่วน: กำลังโหลด / ได้ค่า / ล้มเหลว
class _Part<T> {
  final T? value;
  final Object? error;
  final bool isLoading;

  const _Part.loading() : value = null, error = null, isLoading = true;
  const _Part.ok(T this.value) : error = null, isLoading = false;
  const _Part.failed(Object this.error) : value = null, isLoading = false;
}

class _SectionLoading extends StatelessWidget {
  const _SectionLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      ),
    );
  }
}

// แจ้งเฉพาะการ์ดที่โหลดไม่สำเร็จ พร้อมปุ่มลองใหม่ของการ์ดนั้น
class _SectionError extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _SectionError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final detail = error is ApiException
        ? (error as ApiException).message
        : 'เกิดข้อผิดพลาด กรุณาลองใหม่';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: AppColors.danger,
            size: 30,
          ),
          const SizedBox(height: 8),
          const Text(
            'โหลดข้อมูลส่วนนี้ไม่สำเร็จ',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('ลองใหม่'),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 48),
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyContent extends StatelessWidget {
  final String text;
  final IconData icon;

  const _EmptyContent({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.textMuted, size: 30),
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(fontSize: 17, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
