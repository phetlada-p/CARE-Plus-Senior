import 'json_helpers.dart';

// นัดหมายแพทย์ (ชุดข้อมูล elderly/appointments)
class Appointment {
  final String id;
  final String patientId;
  final String title; // เช่น "นัดติดตามสุขภาพผู้สูงอายุ"
  final String? department; // แผนก เช่น "เวชศาสตร์ครอบครัว"
  final DateTime startsAt;
  final DateTime? endsAt;
  final String? place; // ชื่อสถานที่ จาก location.name
  final List<String> documents; // สิ่งที่ต้องเตรียมไป

  const Appointment({
    required this.id,
    required this.patientId,
    required this.title,
    this.department,
    required this.startsAt,
    this.endsAt,
    this.place,
    this.documents = const [],
  });

  // นับว่าอีกกี่วันถึงวันนัด (0 = วันนี้, ติดลบ = ผ่านไปแล้ว) ตามวันที่ของเครื่อง
  int daysFrom(DateTime now) {
    final n = now.toLocal();
    final s = startsAt.toLocal();
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(s.year, s.month, s.day);
    return day.difference(today).inDays;
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final id = readId(json['id']);
    final patientId =
        readId(json['patient_id']) ??
        readId(readNested(json['related'], 'patients_id'));
    final startsAt = readDate(json['starts_at']);
    if (id == null || patientId == null || startsAt == null) {
      throw const FormatException(
        'appointment: ไม่มี id, patient_id หรือเวลานัด',
      );
    }
    // title มีชื่อชุมชนต่อท้าย "นัด... · บ้านสวนสุข" ตัดออกให้อ่านง่าย
    final title = readString(json['title'])?.split(' · ').first;
    return Appointment(
      id: id,
      patientId: patientId,
      title: title ?? 'นัดพบแพทย์',
      department: readString(json['department']),
      startsAt: startsAt,
      endsAt: readDate(json['ends_at']),
      place: readString(readNested(json['location'], 'name')),
      documents: readStringList(json['documents']),
    );
  }
}
