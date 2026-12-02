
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

class CaregiverHomeScreen extends StatefulWidget {
  final ElderApi api;
  final LocalStore store;

  const CaregiverHomeScreen({
    super.key,
    required this.api,
    required this.store,
  });

  @override
  State<CaregiverHomeScreen> createState() =>
      _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState
    extends State<CaregiverHomeScreen> {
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
    final elder = _elder!;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<Object>([
        widget.api.fetchMedications(elder.id),
        widget.api.fetchReadings(elder.id),
        widget.api.fetchAppointments(elder.id),
        widget.api.fetchActivities(
          community: elder.community,
        ),
        widget.store.loadJoinedActivities(elder.id),
      ]);

      final readings = results[1] as List<Reading>;
      final activities = results[3] as List<Activity>;
      final joinedIds = results[4] as Set<String>;

      if (!mounted) return;

      setState(() {
        _meds = results[0] as List<Medication>;
        _latestReading =
            readings.isEmpty ? null : readings.first;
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
        builder: (_) => ElderSetupScreen(
          api: widget.api,
          store: widget.store,
        ),
      ),
    );

    if (mounted) {
      await _start();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingElder) {
      return const Scaffold(
        body: LoadingView(),
      );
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
      appBar: CareAppBar(
        title: 'โหมดผู้ดูแล',
        showRefresh: true,
        onRefresh: _loading ? null : _loadSummary,
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const LoadingView(
        message: 'กำลังโหลดข้อมูลสุขภาพ...',
      );
    }

    if (_error != null) {
      return MessageView.error(
        _error!,
        onRetry: _loadSummary,
      );
    }

    final elder = _elder!;
    final now = DateTime.now();

    final nextAppointment = _appointments
        .where((a) => a.daysFrom(now) >= 0)
        .firstOrNull;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: RefreshIndicator(
          onRefresh: _loadSummary,
          child: ListView(
            key: PageStorageKey(
              'caregiver-summary-${elder.id}',
            ),
            padding: const EdgeInsets.all(20),
            children: [
              _buildHeader(elder, now),

              const SizedBox(height: 22),

              _buildQuickOverview(),

              const SizedBox(height: 22),

              _Section(
                icon: Icons.medication_rounded,
                title: 'การรับประทานยาวันนี้',
                subtitle: 'Medication',
                color: AppColors.medication,
                children: _meds.isEmpty
                    ? [
                        const _EmptyContent(
                          text: 'ไม่มีรายการยา',
                          icon: Icons.medication_outlined,
                        ),
                      ]
                    : [
                        for (final med in _meds)
                          _MedRow(
                            med: med,
                            now: now,
                          ),
                      ],
              ),

              _Section(
                icon: Icons.monitor_heart_rounded,
                title: 'ข้อมูลสุขภาพล่าสุด',
                subtitle: 'Health Record',
                color: AppColors.health,
                children: [
                  if (_latestReading == null)
                    const _EmptyContent(
                      text: 'ยังไม่มีบันทึกข้อมูลสุขภาพ',
                      icon: Icons.favorite_border_rounded,
                    )
                  else
                    _buildReading(),
                ],
              ),

              _Section(
                icon: Icons.event_available_rounded,
                title: 'นัดพบแพทย์ครั้งถัดไป',
                subtitle: 'Appointment',
                color: AppColors.appointment,
                children: [
                  if (nextAppointment == null)
                    const _EmptyContent(
                      text: 'ไม่มีนัดหมายในขณะนี้',
                      icon: Icons.event_busy_rounded,
                    )
                  else
                    _buildAppointment(nextAppointment),
                ],
              ),

              _Section(
                icon: Icons.directions_walk_rounded,
                title: 'กิจกรรมที่สมัครไว้',
                subtitle: 'Activities',
                color: AppColors.activity,
                children: _joinedActivities.isEmpty
                    ? [
                        const _EmptyContent(
                          text: 'ยังไม่ได้สมัครกิจกรรม',
                          icon: Icons.directions_walk_rounded,
                        ),
                      ]
                    : [
                        for (final activity in _joinedActivities)
                          _ActivityRow(activity: activity),
                      ],
              ),

              const SizedBox(height: 8),

              OutlinedButton.icon(
                onPressed: _changeElder,
                icon: const Icon(
                  Icons.manage_accounts_rounded,
                ),
                label: const Text(
                  'เปลี่ยนผู้สูงอายุของเครื่องนี้',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(56),
                  side: BorderSide(
                    color: AppColors.primary.withValues(
                      alpha: 0.35,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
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

  Widget _buildHeader(Patient elder, DateTime now) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(
                  alpha: 0.10,
                ),
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Icon(
                Icons.health_and_safety_rounded,
                color: AppColors.primary,
                size: 30,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CARE+ SENIOR',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'ระบบดูแลสุขภาพผู้สูงอายุ',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5EE),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.circle,
                    color: Color(0xFF36A879),
                    size: 9,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'ผู้ดูแล',
                    style: TextStyle(
                      color: Color(0xFF27845D),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF39799B),
                Color(0xFF243B53),
              ],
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
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'คุณ${elder.fullName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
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
                  Text(
                    thaiDate(now),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              if (elder.community != null &&
                  elder.community!.isNotEmpty) ...[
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
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickOverview() {
    final cards = [
      _OverviewData(
        icon: Icons.medication_rounded,
        title: 'รายการยา',
        value: '${_meds.length}',
        unit: 'รายการ',
        color: AppColors.medication,
      ),
      _OverviewData(
        icon: Icons.monitor_heart_rounded,
        title: 'ความดัน',
        value: _latestReading == null
            ? '--'
            : '${_latestReading!.systolic}/${_latestReading!.diastolic}',
        unit: 'mmHg',
        color: AppColors.health,
      ),
      _OverviewData(
        icon: Icons.calendar_month_rounded,
        title: 'นัดหมาย',
        value: '${_appointments.where((a) => a.daysFrom(DateTime.now()) >= 0).length}',
        unit: 'รายการ',
        color: AppColors.appointment,
      ),
      _OverviewData(
        icon: Icons.directions_walk_rounded,
        title: 'กิจกรรม',
        value: '${_joinedActivities.length}',
        unit: 'รายการ',
        color: AppColors.activity,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'สรุปข้อมูล',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 116,
          ),
          itemBuilder: (context, index) {
            return _OverviewCard(data: cards[index]);
          },
        ),
      ],
    );
  }

  Widget _buildReading() {
    final reading = _latestReading!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4F3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ค่าความดันโลหิต',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text:
                      '${reading.systolic}/${reading.diastolic}',
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: AppColors.danger,
                  ),
                ),
                const TextSpan(
                  text: ' mmHg',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (reading.pulse != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.danger,
                  size: 17,
                ),
                const SizedBox(width: 6),
                Text(
                  'ชีพจร ${reading.pulse} ครั้ง/นาที',
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'บันทึกเมื่อ ${thaiShortDate(reading.recordedAt)} ${thaiTime(reading.recordedAt)}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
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
              fontSize: 19,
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
            _IconLine(
              icon: Icons.place_rounded,
              text: appointment.place!,
            ),
        ],
      ),
    );
  }
}

class _OverviewData {
  final IconData icon;
  final String title;
  final String value;
  final String unit;
  final Color color;

  const _OverviewData({
    required this.icon,
    required this.title,
    required this.value,
    required this.unit,
    required this.color,
  });
}

class _OverviewCard extends StatelessWidget {
  final _OverviewData data;

  const _OverviewCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              data.icon,
              color: data.color,
              size: 23,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: data.value,
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(
                          text: ' ${data.unit}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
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
        border: Border.all(
          color: AppColors.border,
        ),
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
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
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

  const _MedRow({
    required this.med,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final taken = med.takenOn(now);

    final status = taken
        ? 'รับประทานแล้ว ${thaiTime(med.lastTakenAt!)}'
        : 'ยังไม่ได้รับประทาน';

    final statusColor = taken
        ? const Color(0xFF299B83)
        : AppColors.danger;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medication_rounded,
              color: statusColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med.label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 13,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            taken
                ? Icons.check_circle_rounded
                : Icons.schedule_rounded,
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

  const _ActivityRow({
    required this.activity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.directions_walk_rounded,
            color: AppColors.activity,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              activity.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            thaiShortDate(activity.startsAt),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _IconLine({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 19,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textDark,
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

  const _EmptyContent({
    required this.text,
    required this.icon,
  });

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
          Icon(
            icon,
            color: AppColors.textMuted,
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
