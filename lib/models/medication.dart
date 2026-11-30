import '../utils/thai_format.dart';
import 'json_helpers.dart';

// รายการยา (ชุดข้อมูล elderly/medications)
class Medication {
  final String id;
  final String patientId;
  final String title; // ต้องส่งกลับไปทุกครั้งที่ PATCH
  final String label; // ชื่อยาภาษาไทย
  final String? englishName;
  final String? instruction;
  final String? reminderTime; // เช่น "08:00"
  final int? remainingDays;
  final DateTime? lastTakenAt; // ฟิลด์ที่แอปเราเพิ่มเอง ตอนกด "กินยาแล้ว"

  const Medication({
    required this.id,
    required this.patientId,
    required this.title,
    required this.label,
    this.englishName,
    this.instruction,
    this.reminderTime,
    this.remainingDays,
    this.lastTakenAt,
  });

  // ยาเหลือไม่เกิน 7 วัน ถือว่าใกล้หมด
  bool get isRunningLow => remainingDays != null && remainingDays! <= 7;

  bool takenOn(DateTime day) =>
      lastTakenAt != null && isSameDay(lastTakenAt!, day);

  factory Medication.fromJson(Map<String, dynamic> json) {
    final id = readId(json['id']);
    final patientId =
        readId(json['patient_id']) ??
        readId(readNested(json['related'], 'patients_id'));
    if (id == null || patientId == null) {
      throw const FormatException('medication: ไม่มี id หรือ patient_id');
    }
    final label =
        readString(json['medicine_label']) ??
        readString(json['medicine_name']) ??
        'ยาไม่ระบุชื่อ';
    return Medication(
      id: id,
      patientId: patientId,
      title: readString(json['title']) ?? label,
      label: label,
      englishName: readString(json['medicine_name']),
      instruction: readString(json['instruction']),
      reminderTime: readString(json['reminder_time']),
      remainingDays: readInt(json['remaining_days']),
      lastTakenAt: readDate(json['last_taken_at']),
    );
  }
}
