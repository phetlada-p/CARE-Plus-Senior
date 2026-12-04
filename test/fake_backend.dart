import 'dart:convert';

import 'package:final_project/services/api_client.dart';
import 'package:final_project/services/elder_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// API ปลอมสำหรับทดสอบ เก็บข้อมูลในหน่วยความจำ และจำลองโหมดผิดปกติได้ (เหมือนที่อาจารย์ตั้งได้)
class FakeBackend {
  // success | server_error | invalid_json | wrong_type | empty | ignore_write
  String scenario = 'success';
  // ชื่อชุดข้อมูลที่ให้ตอบ 500 เฉพาะชุด เช่น {'medications'} (ชุดอื่นตอบปกติ)
  Set<String> failingResources = {};
  String? lastTeamId;
  Map<String, dynamic>? lastPatchBody;
  Map<String, dynamic>? lastPostBody;
  int listRequests = 0; // นับจำนวนครั้งที่ขอรายการ (ดูว่าขอครบทุกหน้า)

  final List<Map<String, dynamic>> patients = [
    {
      'id': '1',
      'title': 'ข้อมูลสุขภาพคุณยายมาลี · บ้านสวนสุข',
      'full_name': 'มาลี สายใจ',
      'age_years': 72,
      'location': {'name': 'ชุมชนบ้านสวนสุข'},
    },
    {
      'id': '2',
      'title': 'ข้อมูลสุขภาพคุณตาสมชาย · คลองใส',
      'full_name': 'สมชาย แก้วใส',
      'age_years': 78,
      'location': {'name': 'ชุมชนคลองใส'},
    },
  ];

  final Map<String, Map<String, dynamic>> medications = {
    '1': {
      'id': '1',
      'title': 'รายการยาหลังอาหารเช้า · บ้านสวนสุข',
      'patient_id': '1',
      'medicine_label': 'แอมโลดิพีน',
      'medicine_name': 'Amlodipine',
      'instruction': 'ใช้ตามฉลากและคำสั่งแพทย์',
      'reminder_time': '08:00',
      'remaining_days': 14,
    },
    '2': {
      'id': '2',
      'title': 'รายการยาตามใบนัดคลินิก · คลองใส',
      'patient_id': '2',
      'medicine_label': 'เมตฟอร์มิน',
      'medicine_name': 'Metformin',
      'reminder_time': '12:00',
      'remaining_days': 7,
    },
  };

  final Map<String, Map<String, dynamic>> readings = {
    '1': {
      'id': '1',
      'title': 'บันทึกความดันช่วงเช้า · บ้านสวนสุข',
      'patient_id': '1',
      'systolic_mmhg': 124,
      'diastolic_mmhg': 78,
      'pulse_bpm': 72,
      'recorded_at': '2026-11-08T00:30:00Z',
    },
    '2': {
      'id': '2',
      'title': 'บันทึกความดันหลังพัก · คลองใส',
      'patient_id': '2',
      'systolic_mmhg': 132,
      'diastolic_mmhg': 82,
      'recorded_at': '2026-11-08T00:30:00Z',
    },
    '3': {
      'id': '3',
      'title': 'บันทึกความดันประจำสัปดาห์ · บ้านสวนสุข',
      'patient_id': '1',
      'systolic_mmhg': 118,
      'diastolic_mmhg': 74,
      'recorded_at': '2026-11-01T00:30:00Z',
    },
  };

  // เวลานัดอิงจากวันนี้ เทสต์จะได้ไม่เสียเมื่อวันเปลี่ยน
  final Map<String, Map<String, dynamic>> appointments = {
    '1': {
      'id': '1',
      'title': 'นัดติดตามสุขภาพผู้สูงอายุ · บ้านสวนสุข',
      'patient_id': '1',
      'department': 'เวชศาสตร์ครอบครัว',
      'starts_at': DateTime.now()
          .add(const Duration(days: 3))
          .toUtc()
          .toIso8601String(),
      'location': {'name': 'ชุมชนบ้านสวนสุข'},
      'documents': ['บัตรประชาชน', 'สมุดนัด'],
    },
    '2': {
      'id': '2',
      'title': 'นัดประเมินการเคลื่อนไหว · คลองใส',
      'patient_id': '2',
      'department': 'กายภาพบำบัด',
      'starts_at': DateTime.now()
          .add(const Duration(days: 5))
          .toUtc()
          .toIso8601String(),
    },
    '3': {
      'id': '3',
      'title': 'นัดตรวจเลือด · บ้านสวนสุข',
      'patient_id': '1',
      'starts_at': DateTime.now()
          .subtract(const Duration(days: 10))
          .toUtc()
          .toIso8601String(),
      'documents': ['ผลเลือดเก่า'],
    },
  };

  // กิจกรรมต้องอยู่ในอนาคตเสมอ (แอปซ่อนกิจกรรมที่เริ่มไปแล้ว)
  static String _daysFromNow(int days) =>
      DateTime.now().add(Duration(days: days)).toUtc().toIso8601String();

  final Map<String, Map<String, dynamic>> activities = {
    '1': {
      'id': '1',
      'title': 'เดินช้าในสวนยามเช้า · บ้านสวนสุข',
      'starts_at': _daysFromNow(6),
      'duration_minutes': 30,
      'intensity': 'light',
      'capacity': 20,
      'registered_count': 12,
      'location': {'name': 'ชุมชนบ้านสวนสุข'},
    },
    '2': {
      'id': '2',
      'title': 'ฝึกยืดเหยียดบนเก้าอี้ · คลองใส',
      'starts_at': _daysFromNow(5),
      'capacity': 20,
      'registered_count': 16,
      'location': {'name': 'ชุมชนคลองใส'},
    },
    '3': {
      'id': '3',
      'title': 'ร้องเพลงย้อนวัย · คลองใส',
      'starts_at': _daysFromNow(7),
      'capacity': 10,
      'registered_count': 10,
      'location': {'name': 'ชุมชนคลองใส'},
    },
  };

  ElderApi get api => ElderApi(
    client: ApiClient(
      httpClient: MockClient(_handle),
      baseUrl: 'https://api.test',
      teamId: 'team-test',
    ),
  );

  Future<http.Response> _handle(http.Request req) async {
    lastTeamId = req.headers['X-Team-ID'];

    if (scenario == 'server_error') {
      return _json({
        'error': {'code': 'SERVER_ERROR', 'message': 'boom'},
      }, status: 500);
    }
    if (scenario == 'invalid_json') {
      return http.Response('{ไม่ใช่ json', 200);
    }

    final parts = req.url.pathSegments; // [api, v1, elderly, medications, 1]
    final resource = parts.length > 3 ? parts[3] : '';
    final id = parts.length > 4 ? parts[4] : null;

    // ชุดข้อมูลที่สั่งให้ล้มเหลวเฉพาะชุด (ชุดอื่นยังตอบปกติ)
    if (failingResources.contains(resource)) {
      return _json({
        'error': {'code': 'SERVER_ERROR', 'message': 'boom'},
      }, status: 500);
    }

    final store = switch (resource) {
      'readings' => readings,
      'appointments' => appointments,
      'activities' => activities,
      _ => medications,
    };

    if (id == null && req.method == 'POST') {
      lastPostBody = jsonDecode(req.body) as Map<String, dynamic>;
      final newId = '${100 + store.length}';
      final created = {...lastPostBody!, 'id': newId};
      // ignore_write: ตอบสำเร็จ แต่ไม่บันทึกจริง
      if (scenario != 'ignore_write') store[newId] = created;
      return _json({'data': created}, status: 201);
    }

    if (id == null) {
      List<Map<String, dynamic>> list = resource == 'patients'
          ? patients
          : store.values.toList();
      if (scenario == 'empty') list = [];
      if (scenario == 'wrong_type') {
        return _json({
          'data': [
            for (final _ in list) {'id': true, 'full_name': 123},
          ],
        });
      }
      // แบ่งหน้าเหมือนระบบจริง: limit สูงสุด 100, page เริ่มที่ 1
      final limit = (int.tryParse(req.url.queryParameters['limit'] ?? '') ?? 20)
          .clamp(1, 100);
      final page = int.tryParse(req.url.queryParameters['page'] ?? '') ?? 1;
      listRequests++;
      return _json({
        'data': list.skip((page - 1) * limit).take(limit).toList(),
        'meta': {'total': list.length, 'page': page, 'limit': limit},
      });
    }

    final item = store[id];
    if (item == null) {
      return _json({
        'error': {'code': 'NOT_FOUND', 'message': 'Item not found'},
      }, status: 404);
    }
    if (req.method == 'PATCH') {
      lastPatchBody = jsonDecode(req.body) as Map<String, dynamic>;
      // ignore_write: ตอบ 200 แต่ไม่บันทึกจริง
      if (scenario != 'ignore_write') item.addAll(lastPatchBody!);
    }
    return _json({'data': item});
  }

  http.Response _json(Object body, {int status = 200}) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'x-request-id': 'req-test-1',
    },
  );
}
