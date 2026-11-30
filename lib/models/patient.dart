import 'json_helpers.dart';

// ผู้สูงอายุ (ชุดข้อมูล elderly/patients)
class Patient {
  final String id;
  final String fullName;
  final int? ageYears;
  final String? community; // ชื่อชุมชน จาก location.name
  final List<String> conditions;

  const Patient({
    required this.id,
    required this.fullName,
    this.ageYears,
    this.community,
    this.conditions = const [],
  });

  // ชื่อเล่นสำหรับทักทาย เช่น "มาลี สายใจ" → "มาลี"
  String get firstName => fullName.split(' ').first;

  factory Patient.fromJson(Map<String, dynamic> json) {
    final id = readId(json['id']);
    final fullName = readString(json['full_name']);
    if (id == null || fullName == null) {
      throw const FormatException('patient: ไม่มี id หรือ full_name');
    }
    return Patient(
      id: id,
      fullName: fullName,
      ageYears: readInt(json['age_years']),
      community: readString(readNested(json['location'], 'name')),
      conditions: readStringList(json['conditions']),
    );
  }
}
