import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/patient.dart';
import '../services/api_client.dart';
import '../services/elder_api.dart';
import '../theme/app_theme.dart';
import '../widgets/care_app_bar.dart';

// หน้ากรอกค่าความดันใหม่ แล้วบันทึกลง API (POST)
// บันทึกสำเร็จ → ปิดหน้าและส่งค่าที่บันทึกกลับไป
class AddReadingScreen extends StatefulWidget {
  final ElderApi api;
  final Patient patient;

  const AddReadingScreen({super.key, required this.api, required this.patient});

  @override
  State<AddReadingScreen> createState() => _AddReadingScreenState();
}

class _AddReadingScreenState extends State<AddReadingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _systolic = TextEditingController();
  final _diastolic = TextEditingController();
  final _pulse = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _systolic.dispose();
    _diastolic.dispose();
    _pulse.dispose();
    super.dispose();
  }

  // ตรวจว่าเป็นตัวเลขในช่วงที่เป็นไปได้ (กันพิมพ์ผิด ไม่ใช่การวินิจฉัย)
  String? Function(String?) _range(int min, int max, {bool optional = false}) {
    return (text) {
      final value = text?.trim() ?? '';
      if (value.isEmpty) return optional ? null : 'กรุณากรอกตัวเลข';
      final n = int.tryParse(value);
      if (n == null || n < min || n > max) {
        return 'ตัวเลขควรอยู่ระหว่าง $min ถึง $max';
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final systolic = int.parse(_systolic.text.trim());
    final diastolic = int.parse(_diastolic.text.trim());
    final pulse = int.tryParse(_pulse.text.trim());
    if (systolic <= diastolic) {
      _showError('ความดันตัวบนต้องมากกว่าตัวล่าง');
      return;
    }

    setState(() => _saving = true);
    try {
      final saved = await widget.api.addReading(
        patient: widget.patient,
        systolic: systolic,
        diastolic: diastolic,
        pulse: pulse,
        recordedAt: DateTime.now(),
      );
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      // บันทึกไม่สำเร็จ: ค่าที่กรอกยังอยู่ กดบันทึกใหม่ได้
      _showError(
        'บันทึกไม่สำเร็จ: ${e is ApiException ? e.message : 'เกิดข้อผิดพลาด'}',
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(text, style: const TextStyle(fontSize: 18)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CareAppBar(title: 'บันทึกความดันใหม่'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _NumberField(
                    controller: _systolic,
                    label: 'ความดันตัวบน',
                    validator: _range(60, 260),
                  ),
                  _NumberField(
                    controller: _diastolic,
                    label: 'ความดันตัวล่าง',
                    validator: _range(30, 160),
                  ),
                  _NumberField(
                    controller: _pulse,
                    label: 'ชีพจร (ไม่กรอกก็ได้)',
                    validator: _range(30, 220, optional: true),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 30),
                    label: Text(_saving ? 'กำลังบันทึก...' : 'บันทึก'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ช่องกรอกตัวเลขขนาดใหญ่ รับได้แค่ตัวเลข
class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?) validator;

  const _NumberField({
    required this.controller,
    required this.label,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 22),
          // ไม่ให้ข้อความลอยขึ้นไปค้างบนขอบช่องตอนกำลังกรอก
          floatingLabelBehavior: FloatingLabelBehavior.never,
          errorStyle: const TextStyle(fontSize: 16),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
