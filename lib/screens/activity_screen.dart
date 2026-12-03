import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../models/patient.dart';
import '../services/api_client.dart';
import '../services/elder_api.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import '../utils/thai_format.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';

// หน้า "กิจกรรม": ดูกิจกรรมกลุ่มของชุมชน และสมัครเข้าร่วม
// จำไว้ในเครื่องว่าสมัครกิจกรรมไหนแล้ว
class ActivityScreen extends StatefulWidget {
  final ElderApi api;
  final LocalStore store;
  final Patient patient;

  const ActivityScreen({
    super.key,
    required this.api,
    required this.store,
    required this.patient,
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  bool _loading = true;
  Object? _error;
  List<Activity> _activities = [];
  Set<String> _joined = {};
  String? _saving; // id ของกิจกรรมที่กำลังสมัคร (กันกดซ้ำ)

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
      final activities = await widget.api.fetchActivities(
        community: widget.patient.community,
      );
      final joined = await widget.store.loadJoinedActivities(widget.patient.id);
      if (!mounted) return;
      setState(() {
        _activities = activities;
        _joined = joined;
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

  Future<void> _join(Activity activity) async {
    if (_saving != null) return;

    // ถามก่อน กันกดพลาด
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'สมัคร${activity.name}?',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        content: Text(
          '${thaiDate(activity.startsAt.toLocal())}\nเวลา ${thaiTime(activity.startsAt)}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24),
        ),
        // ปุ่ม 2 ปุ่มวางคู่กัน ขนาดเท่ากัน: ยกเลิก (ขอบเทา) | สมัคร (สีเหลืองแบบไอคอนกิจกรรม)
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textDark,
                    side: const BorderSide(color: AppColors.border, width: 2),
                    minimumSize: const Size.fromHeight(64),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('ยกเลิก'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.activity,
                    minimumSize: const Size.fromHeight(64),
                    textStyle: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('สมัคร'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _saving = activity.id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await widget.api.joinActivity(activity.id);
      await widget.store.addJoinedActivity(widget.patient.id, saved.id);
      if (!mounted) return;
      setState(() {
        _activities = [
          for (final a in _activities) a.id == saved.id ? saved : a,
        ];
        _joined = {..._joined, saved.id};
      });
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primaryDark,
          content: Text(
            'สมัครแล้ว: ${saved.name}',
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            'สมัครไม่สำเร็จ: ${e is ApiException ? e.message : 'เกิดข้อผิดพลาด'}',
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CareAppBar(title: 'กิจกรรม'),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView(message: 'กำลังโหลดกิจกรรม...');
    if (_error != null) return MessageView.error(_error!, onRetry: _load);
    if (_activities.isEmpty) {
      return MessageView(
        icon: Icons.event_busy_rounded,
        title: 'ยังไม่มีกิจกรรม',
        buttonText: 'โหลดใหม่',
        onPressed: _load,
      );
    }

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
                'กิจกรรมชุมชน',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontSize: 36),
              ),
              const SizedBox(height: 20),
              for (final a in _activities)
                _ActivityCard(
                  activity: a,
                  nearHome:
                      a.place != null && a.place == widget.patient.community,
                  joined: _joined.contains(a.id),
                  saving: _saving == a.id,
                  onJoin: () => _join(a),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final Activity activity;
  final bool nearHome;
  final bool joined;
  final bool saving;
  final VoidCallback onJoin;

  const _ActivityCard({
    required this.activity,
    required this.nearHome,
    required this.joined,
    required this.saving,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final a = activity;
    final details = [
      if (a.durationMinutes != null) '${a.durationMinutes} นาที',
      if (a.intensityThai != null) 'ออกแรง${a.intensityThai}',
    ].join(' · ');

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
          if (nearHome)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.iconBg,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                'ใกล้บ้านคุณ',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ),
          Text(
            a.name,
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
          _InfoRow(
            icon: Icons.schedule_rounded,
            text: 'เวลา ${thaiTime(a.startsAt)}',
          ),
          if (details.isNotEmpty)
            _InfoRow(icon: Icons.timer_outlined, text: details),
          if (a.place != null)
            _InfoRow(icon: Icons.place_rounded, text: a.place!),
          if (a.capacity != null)
            _InfoRow(
              icon: Icons.groups_rounded,
              text: 'สมัครแล้ว ${a.registeredCount} จาก ${a.capacity} คน',
            ),
          const SizedBox(height: 16),
          if (joined)
            const _StatusBadge(
              icon: Icons.check_circle_rounded,
              text: 'คุณสมัครแล้ว',
              color: AppColors.elder,
            )
          else if (a.isFull)
            const _StatusBadge(
              icon: Icons.block_rounded,
              text: 'เต็มแล้ว',
              color: AppColors.textMuted,
            )
          else
            // ปุ่มสีเหลืองเหมือนไอคอนกิจกรรม กว้างพอดีกับข้อความ
            Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.activity,
                  disabledBackgroundColor: AppColors.activity.withValues(
                    alpha: 0.6,
                  ),
                  disabledForegroundColor: Colors.white,
                  minimumSize: const Size(0, 72),
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  textStyle: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: saving ? null : onJoin,
                icon: saving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.how_to_reg_rounded, size: 36),
                label: Text(saving ? 'กำลังสมัคร...' : 'สมัครเข้าร่วม'),
              ),
            ),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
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

// แสดงแทนปุ่ม เมื่อสมัครแล้ว หรือกิจกรรมเต็ม
class _StatusBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _StatusBadge({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.iconBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 36, color: color),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
