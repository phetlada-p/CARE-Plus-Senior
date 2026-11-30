import 'package:flutter/material.dart';

import '../models/patient.dart';
import '../services/elder_api.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';

// โหมดผู้ดูแล: เลือกว่าเครื่องนี้เป็นของผู้สูงอายุคนไหน แล้วจำไว้ในเครื่อง
// ผู้สูงอายุจะได้ไม่ต้องหาชื่อตัวเองจากรายชื่อคนอื่น
class ElderSetupScreen extends StatefulWidget {
  final ElderApi api;
  final LocalStore store;
  // เรียกเมื่อเลือกเสร็จและจะไปหน้าสรุป (ถ้าไม่ส่งมา = ปิดหน้านี้กลับไปหน้าเดิม)
  final VoidCallback? onDone;

  const ElderSetupScreen({
    super.key,
    required this.api,
    required this.store,
    this.onDone,
  });

  @override
  State<ElderSetupScreen> createState() => _ElderSetupScreenState();
}

class _ElderSetupScreenState extends State<ElderSetupScreen> {
  late Future<List<Patient>> _future;
  Patient? _current; // ผู้สูงอายุที่ตั้งไว้ตอนนี้ (null = ยังไม่เคยตั้ง)

  @override
  void initState() {
    super.initState();
    _future = widget.api.fetchPatients();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    final saved = await widget.store.loadElder();
    if (mounted) setState(() => _current = saved);
  }

  void _reload() {
    setState(() => _future = widget.api.fetchPatients());
  }

  Future<void> _pick(Patient patient) async {
    await widget.store.saveElder(patient);
    if (!mounted) return;
    setState(() => _current = patient);

    final openElder = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_rounded,
          size: 56,
          color: AppColors.elder,
        ),
        title: const Text('ตั้งค่าเรียบร้อย', textAlign: TextAlign.center),
        content: Text(
          'เครื่องนี้เป็นของคุณ${patient.fullName}\n'
          'ส่งเครื่องให้ผู้สูงอายุใช้ได้เลย',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20),
        ),
        // ปุ่มเรียงบน-ล่าง เต็มความกว้าง จอมือถือแคบก็ไม่เบี้ยว
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('เปิดโหมดผู้สูงอายุ'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  'ไปหน้าสรุปของผู้ดูแล',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (openElder == true) {
      Navigator.pushReplacementNamed(context, '/elder');
    } else if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CareAppBar(title: 'โหมดผู้ดูแล'),
      body: SafeArea(
        child: FutureBuilder<List<Patient>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LoadingView(message: 'กำลังโหลดรายชื่อ...');
            }
            if (snapshot.hasError) {
              return MessageView.error(snapshot.error!, onRetry: _reload);
            }
            final patients = snapshot.data!;
            if (patients.isEmpty) {
              return MessageView(
                icon: Icons.person_search_rounded,
                title: 'ยังไม่มีรายชื่อผู้สูงอายุ',
                detail: 'ยังไม่มีผู้สูงอายุในระบบ กดโหลดใหม่อีกครั้ง',
                buttonText: 'โหลดใหม่',
                onPressed: _reload,
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(
                      'ตั้งค่าเครื่องให้ผู้สูงอายุ',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _current == null
                          ? 'เลือกผู้สูงอายุที่จะใช้เครื่องนี้'
                          : 'ตอนนี้ตั้งไว้ให้คุณ${_current!.fullName} '
                                'แตะชื่ออื่นเพื่อเปลี่ยน',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    for (final p in patients)
                      _PatientTile(
                        patient: p,
                        selected: p.id == _current?.id,
                        onTap: () => _pick(p),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PatientTile extends StatelessWidget {
  final Patient patient;
  final bool selected;
  final VoidCallback onTap;

  const _PatientTile({
    required this.patient,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // ชื่อซ้ำกันได้ จึงแสดงอายุและชุมชนให้แยกออก
    final details = [
      if (patient.ageYears != null) 'อายุ ${patient.ageYears} ปี',
      if (patient.community != null) patient.community!,
    ].join(' · ');
    const color = AppColors.caregiver;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? AppColors.textDark : AppColors.border,
                width: selected ? 2 : 1.5,
              ),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.caregiverLight,
                  child: Icon(Icons.person_rounded, size: 34, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.fullName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (details.isNotEmpty)
                        Text(
                          details,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 32,
                    color: AppColors.textDark,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
