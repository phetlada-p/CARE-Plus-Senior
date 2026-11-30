import '../models/activity.dart';
import '../models/appointment.dart';
import '../models/json_helpers.dart';
import '../models/medication.dart';
import '../models/patient.dart';
import '../models/reading.dart';
import 'api_client.dart';

// เรียก API ของหัวข้อ "ดูแลผู้สูงอายุ"
class ElderApi {
  final ApiClient _client;

  ElderApi({ApiClient? client}) : _client = client ?? ApiClient();

  Future<List<Patient>> fetchPatients() async {
    final raw = await _client.getList('elderly/patients');
    return _parseList(raw, Patient.fromJson);
  }

  // API กรองตาม patient_id ไม่ได้ จึงดึงมาทั้งหมดแล้วกรองในแอป
  Future<List<Medication>> fetchMedications(String patientId) async {
    final raw = await _client.getList('elderly/medications');
    final all = _parseList(raw, Medication.fromJson);
    return all.where((m) => m.patientId == patientId).toList();
  }

  // บันทึกว่ากินยาแล้ว (PATCH) แล้วอ่านกลับมาตรวจว่าบันทึกจริง ไม่เชื่อแค่ HTTP 200
  Future<Medication> markTaken(Medication med, DateTime takenAt) async {
    // ปัดเหลือแค่ "วินาที" ก่อนส่ง: บน Android เวลาละเอียดถึงไมโครวินาที
    // ถ้าระบบเก็บได้แค่มิลลิวินาที อ่านกลับมาจะไม่ตรง แล้วแอปจะเข้าใจผิดว่าบันทึกไม่สำเร็จ
    final t = takenAt.toUtc();
    final sent = DateTime.utc(
      t.year,
      t.month,
      t.day,
      t.hour,
      t.minute,
      t.second,
    ).toIso8601String();
    final path = 'elderly/medications/${med.id}';

    await _client.patch(path, {'title': med.title, 'last_taken_at': sent});

    final Medication saved;
    try {
      saved = Medication.fromJson(await _client.getItem(path));
    } on FormatException {
      throw ApiException('ข้อมูลจากระบบผิดรูปแบบ ยังไม่ได้บันทึก กรุณาลองใหม่');
    }
    final savedAt = saved.lastTakenAt;
    if (savedAt == null || !savedAt.isAtSameMomentAs(DateTime.parse(sent))) {
      throw ApiException('ระบบยังไม่ได้บันทึก กรุณาลองใหม่');
    }
    return saved;
  }

  // ค่าความดันของผู้สูงอายุคนนี้ เรียงล่าสุดขึ้นก่อน
  Future<List<Reading>> fetchReadings(String patientId) async {
    final raw = await _client.getList('elderly/readings');
    final all = _parseList(raw, Reading.fromJson);
    return all.where((r) => r.patientId == patientId).toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  // บันทึกค่าความดันใหม่ (POST) แล้วอ่านกลับมาตรวจว่าบันทึกจริง
  Future<Reading> addReading({
    required Patient patient,
    required int systolic,
    required int diastolic,
    int? pulse,
    required DateTime recordedAt,
  }) async {
    final Reading saved;
    try {
      final created = await _client.post('elderly/readings', {
        'title': 'บันทึกความดัน · ${patient.fullName}',
        'patient_id': patient.id,
        'systolic_mmhg': systolic,
        'diastolic_mmhg': diastolic,
        'pulse_bpm': ?pulse, // ? = ถ้าเป็น null จะไม่ใส่ฟิลด์นี้
        'recorded_at': recordedAt.toUtc().toIso8601String(),
        'measurement_type': 'blood_pressure',
        'unit': 'mmHg',
      });
      final id = readId(created['id']);
      if (id == null) throw const FormatException('ไม่มี id');
      saved = Reading.fromJson(await _client.getItem('elderly/readings/$id'));
    } on FormatException {
      throw ApiException('ข้อมูลจากระบบผิดรูปแบบ ยังไม่ได้บันทึก กรุณาลองใหม่');
    }
    if (saved.patientId != patient.id ||
        saved.systolic != systolic ||
        saved.diastolic != diastolic) {
      throw ApiException('ระบบยังไม่ได้บันทึก กรุณาลองใหม่');
    }
    return saved;
  }

  // นัดหมายของผู้สูงอายุคนนี้: นัดที่ยังไม่ถึงขึ้นก่อน (ใกล้สุดก่อน) แล้วตามด้วยนัดที่ผ่านไปแล้ว
  Future<List<Appointment>> fetchAppointments(
    String patientId, {
    DateTime? now,
  }) async {
    final raw = await _client.getList('elderly/appointments');
    final mine = _parseList(
      raw,
      Appointment.fromJson,
    ).where((a) => a.patientId == patientId).toList();
    final today = now ?? DateTime.now();
    final upcoming = mine.where((a) => a.daysFrom(today) >= 0).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final past = mine.where((a) => a.daysFrom(today) < 0).toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
    return [...upcoming, ...past];
  }

  // กิจกรรมที่ยังไม่เริ่ม (ไม่ผูกกับผู้สูงอายุ) กิจกรรมในชุมชนเดียวกันขึ้นก่อน แล้วเรียงตามเวลา
  // กิจกรรมที่เริ่มไปแล้วไม่แสดง จะได้ไม่มีปุ่มสมัครกิจกรรมที่จบไปแล้ว
  Future<List<Activity>> fetchActivities({
    String? community,
    DateTime? now,
  }) async {
    final raw = await _client.getList('elderly/activities');
    final current = now ?? DateTime.now();
    final upcoming = _parseList(
      raw,
      Activity.fromJson,
    ).where((a) => a.startsAt.isAfter(current)).toList();
    int nearFirst(Activity a) => a.place == community ? 0 : 1;
    return upcoming..sort((a, b) {
      final byPlace = nearFirst(a).compareTo(nearFirst(b));
      return byPlace != 0 ? byPlace : a.startsAt.compareTo(b.startsAt);
    });
  }

  // สมัครเข้าร่วม: อ่านจำนวนล่าสุดก่อน → เพิ่ม 1 (PATCH) → อ่านกลับมาตรวจ
  Future<Activity> joinActivity(String activityId) async {
    final path = 'elderly/activities/$activityId';
    try {
      final current = Activity.fromJson(await _client.getItem(path));
      if (current.isFull) {
        throw ApiException('กิจกรรมนี้เต็มแล้ว');
      }
      final expected = current.registeredCount + 1;
      await _client.patch(path, {
        'title': current.title,
        'registered_count': expected,
      });
      final saved = Activity.fromJson(await _client.getItem(path));
      if (saved.registeredCount != expected) {
        throw ApiException('ระบบยังไม่ได้บันทึก กรุณาลองใหม่');
      }
      return saved;
    } on FormatException {
      throw ApiException('ข้อมูลจากระบบผิดรูปแบบ ยังไม่ได้บันทึก กรุณาลองใหม่');
    }
  }

  // แปลง JSON ทีละรายการ ข้ามรายการที่เสีย
  // แต่ถ้ามีข้อมูลมาแล้วเสียทั้งหมด ให้ถือว่าผิดรูปแบบ (ไม่ใช่ "ไม่มีข้อมูล")
  List<T> _parseList<T>(
    List<Object?> raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final items = <T>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      try {
        items.add(fromJson(item));
      } on FormatException {
        // ข้ามรายการนี้
      }
    }
    if (raw.isNotEmpty && items.isEmpty) {
      throw ApiException('ข้อมูลจากระบบผิดรูปแบบ กรุณาลองใหม่');
    }
    return items;
  }
}
