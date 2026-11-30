// ตัวช่วยอ่าน JSON แบบปลอดภัย: ถ้าชนิดข้อมูลผิดจะได้ null แทนที่แอปจะล่ม

String? readId(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  if (value is num) return value.toInt().toString();
  return null;
}

String? readString(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value;
  return null;
}

int? readInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? readDate(Object? value) {
  if (value is String) return DateTime.tryParse(value);
  return null;
}

List<String> readStringList(Object? value) {
  if (value is List) return value.whereType<String>().toList();
  return const [];
}

// อ่านค่าใน object ย่อย เช่น location.name
Object? readNested(Object? object, String key) {
  if (object is Map) return object[key];
  return null;
}
