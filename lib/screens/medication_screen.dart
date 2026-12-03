import 'package:flutter/material.dart';

import '../models/medication.dart';
import '../models/patient.dart';
import '../services/api_client.dart';
import '../services/elder_api.dart';
import '../theme/app_theme.dart';
import '../utils/thai_format.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';

// หน้า "ยาของฉัน": ดูยาของตัวเอง และกด "กินยาแล้ว" เพื่อบันทึกลง API
class MedicationScreen extends StatefulWidget {
  final ElderApi api;
  final Patient patient;

  const MedicationScreen({super.key, required this.api, required this.patient});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  bool _loading = true;
  Object? _error;
  List<Medication> _meds = [];
  final Set<String> _saving = {}; // id ของยาที่กำลังบันทึก (กันกดซ้ำ)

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
      final meds = await widget.api.fetchMedications(widget.patient.id);
      if (!mounted) return;
      setState(() {
        _meds = meds;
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

  Future<void> _markTaken(Medication med) async {
    if (_saving.contains(med.id)) return;
    setState(() => _saving.add(med.id));
    final messenger = ScaffoldMessenger.of(context);

    try {
      final saved = await widget.api.markTaken(med, DateTime.now());
      if (!mounted) return;
      // บันทึกสำเร็จ: ปุ่มแดงเปลี่ยนเป็นแถบเขียว "กินยาแล้ว" ก็พอ ไม่ต้องมีแถบเด้ง
      setState(() {
        _meds = [for (final m in _meds) m.id == saved.id ? saved : m];
      });
    } catch (e) {
      // บันทึกไม่สำเร็จ: ปุ่มยังอยู่ให้กดใหม่ได้
      final text = e is ApiException ? e.message : 'เกิดข้อผิดพลาด';
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            'บันทึกไม่สำเร็จ: $text',
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving.remove(med.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CareAppBar(title: 'ยาของฉัน'),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView(message: 'กำลังโหลดรายการยา...');
    if (_error != null) return MessageView.error(_error!, onRetry: _load);
    if (_meds.isEmpty) {
      return MessageView(
        icon: Icons.medication_outlined,
        title: 'ยังไม่มีรายการยา',
        detail: 'ให้ผู้ดูแลเพิ่มรายการยาในระบบ แล้วกดโหลดใหม่',
        buttonText: 'โหลดใหม่',
        onPressed: _load,
      );
    }

    final now = DateTime.now();
    final takenCount = _meds.where((m) => m.takenOn(now)).length;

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
              Text(
                'ยาของคุณ${widget.patient.firstName}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'วันนี้กินแล้ว $takenCount จาก ${_meds.length} รายการ',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              for (final med in _meds)
                _MedicationCard(
                  med: med,
                  takenToday: med.takenOn(now),
                  saving: _saving.contains(med.id),
                  onTaken: () => _markTaken(med),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  final Medication med;
  final bool takenToday;
  final bool saving;
  final VoidCallback onTaken;

  const _MedicationCard({
    required this.med,
    required this.takenToday,
    required this.saving,
    required this.onTaken,
  });

  @override
  Widget build(BuildContext context) {
    const color = AppColors.medication;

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
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.iconBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.medication_rounded,
                  size: 36,
                  color: color,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med.label,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (med.englishName != null && med.englishName != med.label)
                      Text(
                        med.englishName!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (med.reminderTime != null)
            _InfoRow(
              icon: Icons.schedule_rounded,
              text: 'เวลา ${med.reminderTime} น.',
            ),
          if (med.instruction != null)
            _InfoRow(icon: Icons.info_outline_rounded, text: med.instruction!),
          if (med.remainingDays != null)
            _InfoRow(
              icon: med.isRunningLow
                  ? Icons.warning_amber_rounded
                  : Icons.inventory_2_outlined,
              text: med.isRunningLow
                  ? 'ยาเหลืออีก ${med.remainingDays} วัน ใกล้หมดแล้ว'
                  : 'ยาเหลืออีก ${med.remainingDays} วัน',
              color: med.isRunningLow ? AppColors.warning : null,
            ),
          const SizedBox(height: 16),
          if (takenToday)
            _TakenBadge(time: med.lastTakenAt!)
          else
            ElevatedButton.icon(
              // ยังไม่กิน = ปุ่มสีแดง สูงกว่าปุ่มปกติ 20% (60 → 72) กดง่ายขึ้น
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                disabledBackgroundColor: AppColors.danger.withValues(
                  alpha: 0.6,
                ),
                disabledForegroundColor: Colors.white,
                minimumSize: const Size.fromHeight(_buttonHeight),
              ),
              // ระหว่างบันทึกกดซ้ำไม่ได้
              onPressed: saving ? null : onTaken,
              icon: saving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 30),
              label: Text(saving ? 'กำลังบันทึก...' : 'ยังไม่กินยา'),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const _InfoRow({required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textDark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ใหญ่กว่าเดิม 20%: ไอคอน 26 → 31, ตัวอักษร 20 → 24
          Icon(icon, size: 31, color: c),
          const SizedBox(width: 10),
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

// ความสูงปุ่มกินยา: สูงกว่าปุ่มปกติ (60) 20%
const double _buttonHeight = 72;

// แสดงแทนปุ่ม เมื่อวันนี้กินยานี้แล้ว (สีเขียว สูงเท่าปุ่ม)
class _TakenBadge extends StatelessWidget {
  final DateTime time;
  const _TakenBadge({required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: _buttonHeight),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.elder,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_rounded, size: 30, color: Colors.white),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'กินยาแล้ว ${thaiTime(time)}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
