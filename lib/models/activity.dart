import 'json_helpers.dart';

// กิจกรรมกลุ่มของชุมชน (ชุดข้อมูล elderly/activities)
class Activity {
  final String id;
  final String title; // title เต็มจาก API ต้องส่งกลับไปตอน PATCH
  final DateTime startsAt;
  final int? durationMinutes;
  final String? intensity; // เช่น "light"
  final int? capacity; // รับได้กี่คน
  final int registeredCount; // สมัครแล้วกี่คน
  final String? place; // ชื่อชุมชน จาก location.name

  const Activity({
    required this.id,
    required this.title,
    required this.startsAt,
    this.durationMinutes,
    this.intensity,
    this.capacity,
    this.registeredCount = 0,
    this.place,
  });

  // ชื่อที่แสดง: ตัดชื่อชุมชนท้าย title ออก "เดินช้าในสวนยามเช้า · บ้านสวนสุข" → "เดินช้าในสวนยามเช้า"
  String get name => title.split(' · ').first;

  bool get isFull => capacity != null && registeredCount >= capacity!;

  // แปลงระดับความหนักเป็นภาษาไทย
  String? get intensityThai => switch (intensity) {
    null => null,
    'light' => 'เบา',
    'moderate' => 'ปานกลาง',
    'high' || 'vigorous' => 'หนัก',
    _ => intensity,
  };

  factory Activity.fromJson(Map<String, dynamic> json) {
    final id = readId(json['id']);
    final title = readString(json['title']);
    final startsAt = readDate(json['starts_at']);
    if (id == null || title == null || startsAt == null) {
      throw const FormatException('activity: ไม่มี id, title หรือเวลาเริ่ม');
    }
    return Activity(
      id: id,
      title: title,
      startsAt: startsAt,
      durationMinutes: readInt(json['duration_minutes']),
      intensity: readString(json['intensity']),
      capacity: readInt(json['capacity']),
      registeredCount: readInt(json['registered_count']) ?? 0,
      place: readString(readNested(json['location'], 'name')),
    );
  }
}
