import 'json_helpers.dart';

// ค่าความดันที่วัดได้ 1 ครั้ง (ชุดข้อมูล elderly/readings)
class Reading {
  final String id;
  final String patientId;
  final int systolic; // ความดันตัวบน (mmHg)
  final int diastolic; // ความดันตัวล่าง (mmHg)
  final int? pulse; // ชีพจร (ครั้ง/นาที)
  final DateTime recordedAt;

  const Reading({
    required this.id,
    required this.patientId,
    required this.systolic,
    required this.diastolic,
    this.pulse,
    required this.recordedAt,
  });

  factory Reading.fromJson(Map<String, dynamic> json) {
    final id = readId(json['id']);
    final patientId =
        readId(json['patient_id']) ??
        readId(readNested(json['related'], 'patients_id'));
    final systolic = readInt(json['systolic_mmhg']);
    final diastolic = readInt(json['diastolic_mmhg']);
    final recordedAt =
        readDate(json['recorded_at']) ?? readDate(json['created_at']);
    if (id == null ||
        patientId == null ||
        systolic == null ||
        diastolic == null ||
        recordedAt == null) {
      throw const FormatException('reading: ข้อมูลความดันไม่ครบ');
    }
    return Reading(
      id: id,
      patientId: patientId,
      systolic: systolic,
      diastolic: diastolic,
      pulse: readInt(json['pulse_bpm']),
      recordedAt: recordedAt,
    );
  }
}
