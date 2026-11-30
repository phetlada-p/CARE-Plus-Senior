import 'package:flutter/material.dart';

import '../models/patient.dart';
import '../models/reading.dart';
import '../services/elder_api.dart';
import '../theme/app_theme.dart';
import '../utils/thai_format.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';
import 'add_reading_screen.dart';

// หน้า "บันทึกสุขภาพ": ดูค่าความดันของตัวเอง และบันทึกค่าใหม่ลง API
class HealthScreen extends StatefulWidget {
  final ElderApi api;
  final Patient patient;

  const HealthScreen({super.key, required this.api, required this.patient});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  bool _loading = true;
  Object? _error;
  List<Reading> _readings = []; // ล่าสุดอยู่บนสุด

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
      final readings = await widget.api.fetchReadings(widget.patient.id);
      if (!mounted) return;
      setState(() {
        _readings = readings;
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

  Future<void> _openAdd() async {
    final saved = await Navigator.push<Reading>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddReadingScreen(api: widget.api, patient: widget.patient),
      ),
    );
    if (saved == null || !mounted) return;
    // ใส่ค่าที่เพิ่งบันทึกไว้บนสุดเลย ไม่ต้องโหลดใหม่ทั้งหมด
    setState(() => _readings = [saved, ..._readings]);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryDark,
        content: Text(
          'บันทึกแล้ว: ความดัน ${saved.systolic}/${saved.diastolic}',
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CareAppBar(
        title: 'บันทึกสุขภาพ',
        showRefresh: true,
        onRefresh: _loading ? null : _load,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView(message: 'กำลังโหลดค่าความดัน...');
    if (_error != null) return MessageView.error(_error!, onRetry: _load);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // หน้านี้ตัวหนังสือใหญ่กว่าปกติ 20% อ่านค่าความดันได้ชัด
              Text(
                'ความดันของคุณ${widget.patient.firstName}',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontSize: 36),
              ),
              const SizedBox(height: 20),
              // ปุ่มใหญ่ขึ้น (สูง 72) แต่กว้างพอดีกับข้อความ ไม่ยืดเต็มจอ
              Center(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 72),
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    textStyle: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _openAdd,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 36),
                  label: const Text('บันทึกความดันใหม่'),
                ),
              ),
              const SizedBox(height: 24),
              if (_readings.isEmpty)
                Text(
                  'ยังไม่มีบันทึกความดัน',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24),
                )
              else ...[
                Text(
                  'ล่าสุด',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 29),
                ),
                const SizedBox(height: 8),
                _LatestCard(reading: _readings.first),
                if (_readings.length > 1) ...[
                  const SizedBox(height: 24),
                  Text(
                    'ครั้งก่อน ๆ',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontSize: 29),
                  ),
                  const SizedBox(height: 8),
                  for (final r in _readings.skip(1)) _HistoryRow(reading: r),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ค่าล่าสุด ตัวเลขใหญ่อ่านง่าย
class _LatestCard extends StatelessWidget {
  final Reading reading;
  const _LatestCard({required this.reading});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            '${reading.systolic}/${reading.diastolic}',
            style: const TextStyle(
              fontSize: 58,
              fontWeight: FontWeight.bold,
              color: AppColors.danger, // ตัวเลขความดันสีแดง
            ),
          ),
          const Text(
            'mmHg',
            style: TextStyle(fontSize: 22, color: AppColors.textMuted),
          ),
          if (reading.pulse != null) ...[
            const SizedBox(height: 8),
            Text(
              'ชีพจร ${reading.pulse} ครั้ง/นาที',
              style: const TextStyle(fontSize: 26),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '${thaiShortDate(reading.recordedAt)} เวลา ${thaiTime(reading.recordedAt)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

// ค่าครั้งก่อน ๆ แถวเล็ก
class _HistoryRow extends StatelessWidget {
  final Reading reading;
  const _HistoryRow({required this.reading});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${thaiShortDate(reading.recordedAt)}\n${thaiTime(reading.recordedAt)}',
              style: const TextStyle(fontSize: 22, color: AppColors.textMuted),
            ),
          ),
          Text(
            '${reading.systolic}/${reading.diastolic}',
            style: const TextStyle(fontSize: 31, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
