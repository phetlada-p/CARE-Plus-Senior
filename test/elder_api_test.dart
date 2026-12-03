import 'package:final_project/models/appointment.dart';
import 'package:final_project/models/medication.dart';
import 'package:final_project/models/patient.dart';
import 'package:final_project/models/reading.dart';
import 'package:final_project/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_backend.dart';

void main() {
  late FakeBackend backend;

  setUp(() => backend = FakeBackend());

  group('อ่านรายการยา', () {
    test('ได้เฉพาะยาของผู้สูงอายุคนนั้น และส่ง X-Team-ID', () async {
      final meds = await backend.api.fetchMedications('1');
      expect(meds.map((m) => m.label), ['แอมโลดิพีน']);
      expect(backend.lastTeamId, 'team-test');
    });

    test('ไม่มีข้อมูล → ได้ลิสต์ว่าง (ไม่ใช่ error)', () async {
      backend.scenario = 'empty';
      expect(await backend.api.fetchMedications('1'), isEmpty);
    });

    test(
      'ระบบขัดข้อง 500 → ApiException ข้อความไทย พร้อมรหัสอ้างอิง',
      () async {
        backend.scenario = 'server_error';
        await expectLater(
          backend.api.fetchMedications('1'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.message, 'message', contains('ขัดข้อง'))
                .having((e) => e.requestId, 'requestId', 'req-test-1'),
          ),
        );
      },
    );

    test('JSON เสีย → ApiException ไม่ล่ม', () async {
      backend.scenario = 'invalid_json';
      await expectLater(
        backend.api.fetchMedications('1'),
        throwsA(isA<ApiException>()),
      );
    });

    test(
      'ชนิดข้อมูลผิดทั้งหมด → แจ้งว่าผิดรูปแบบ ไม่ใช่ "ไม่มีข้อมูล"',
      () async {
        backend.scenario = 'wrong_type';
        await expectLater(
          backend.api.fetchPatients(),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              contains('ผิดรูปแบบ'),
            ),
          ),
        );
      },
    );
  });

  group('กดกินยาแล้ว', () {
    test(
      'ส่ง PATCH พร้อม title และ last_taken_at แล้วอ่านกลับมาได้ค่าเดิม',
      () async {
        final med = (await backend.api.fetchMedications('1')).single;
        final at = DateTime.utc(2026, 11, 30, 1, 15);

        final saved = await backend.api.markTaken(med, at);

        expect(backend.lastPatchBody!['title'], med.title);
        expect(backend.lastPatchBody!['last_taken_at'], at.toIso8601String());
        expect(saved.lastTakenAt, at);
      },
    );

    test(
      'เวลาละเอียดถึงไมโครวินาที (Android) → ปัดเหลือวินาทีก่อนส่ง',
      () async {
        final med = (await backend.api.fetchMedications('1')).single;
        final at = DateTime.utc(2026, 11, 30, 1, 15, 36, 157, 123);

        final saved = await backend.api.markTaken(med, at);

        expect(
          backend.lastPatchBody!['last_taken_at'],
          '2026-11-30T01:15:36.000Z',
        );
        expect(saved.lastTakenAt, DateTime.utc(2026, 11, 30, 1, 15, 36));
      },
    );

    test('ระบบตอบ 200 แต่ไม่ได้บันทึกจริง → ต้องแจ้งว่าไม่สำเร็จ', () async {
      final med = (await backend.api.fetchMedications('1')).single;
      backend.scenario = 'ignore_write';
      await expectLater(
        backend.api.markTaken(med, DateTime.now()),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('แปลง JSON ของยา', () {
    test('ตัวเลขที่มาเป็นข้อความก็อ่านได้', () {
      final med = Medication.fromJson({
        'id': 5,
        'patient_id': '5',
        'medicine_label': 'ยา ก',
        'remaining_days': '3',
      });
      expect(med.id, '5');
      expect(med.remainingDays, 3);
      expect(med.isRunningLow, isTrue);
      expect(med.title, 'ยา ก'); // ไม่มี title ใช้ชื่อยาแทน
    });

    test('ไม่มี patient_id → FormatException', () {
      expect(
        () => Medication.fromJson({'id': '1', 'medicine_label': 'ยา ก'}),
        throwsFormatException,
      );
    });
  });

  group('บันทึกสุขภาพ (ค่าความดัน)', () {
    const malee = Patient(id: '1', fullName: 'มาลี สายใจ');

    test('ได้เฉพาะของผู้สูงอายุคนนั้น เรียงล่าสุดก่อน', () async {
      final readings = await backend.api.fetchReadings('1');
      expect(readings.map((r) => r.id), ['1', '3']);
    });

    test(
      'บันทึกค่าใหม่ (POST) ส่ง title + patient_id แล้วอ่านกลับมาได้',
      () async {
        final at = DateTime.utc(2026, 11, 30, 1, 0);
        final saved = await backend.api.addReading(
          patient: malee,
          systolic: 130,
          diastolic: 85,
          pulse: 70,
          recordedAt: at,
        );

        expect(backend.lastPostBody!['title'], contains('มาลี สายใจ'));
        expect(backend.lastPostBody!['patient_id'], '1');
        expect(backend.lastPostBody!['pulse_bpm'], 70);
        expect(saved.systolic, 130);
        expect(saved.recordedAt, at);
        expect((await backend.api.fetchReadings('1')).first.id, saved.id);
      },
    );

    test('ไม่กรอกชีพจร → ไม่ส่ง pulse_bpm', () async {
      await backend.api.addReading(
        patient: malee,
        systolic: 120,
        diastolic: 80,
        recordedAt: DateTime.now(),
      );
      expect(backend.lastPostBody!.containsKey('pulse_bpm'), isFalse);
    });

    test('ระบบตอบสำเร็จแต่ไม่ได้บันทึกจริง → ต้องแจ้งว่าไม่สำเร็จ', () async {
      backend.scenario = 'ignore_write';
      await expectLater(
        backend.api.addReading(
          patient: malee,
          systolic: 120,
          diastolic: 80,
          recordedAt: DateTime.now(),
        ),
        throwsA(isA<ApiException>()),
      );
    });

    test('ข้อมูลความดันไม่ครบ → FormatException', () {
      expect(
        () => Reading.fromJson({'id': '1', 'patient_id': '1'}),
        throwsFormatException,
      );
    });
  });

  group('นัดหมายแพทย์', () {
    test('ได้เฉพาะของผู้สูงอายุคนนั้น นัดที่ยังไม่ถึงขึ้นก่อน', () async {
      final list = await backend.api.fetchAppointments('1');
      expect(list.map((a) => a.id), ['1', '3']);
      expect(list.first.title, 'นัดติดตามสุขภาพผู้สูงอายุ'); // ตัดชื่อชุมชนออก
      expect(list.first.place, 'ชุมชนบ้านสวนสุข');
      expect(list.first.documents, ['บัตรประชาชน', 'สมุดนัด']);
    });

    test('นับวันถึงนัดตามวันที่ ไม่ใช่ตามชั่วโมง', () {
      final a = Appointment.fromJson({
        'id': '1',
        'patient_id': '1',
        'starts_at': DateTime(2026, 12, 3, 9).toUtc().toIso8601String(),
      });
      expect(a.daysFrom(DateTime(2026, 11, 30, 23)), 3);
      expect(a.daysFrom(DateTime(2026, 12, 2, 8)), 1);
      expect(a.daysFrom(DateTime(2026, 12, 3, 20)), 0);
      expect(a.daysFrom(DateTime(2026, 12, 4, 8)), -1);
    });

    test('ไม่มีเวลานัด → FormatException', () {
      expect(
        () => Appointment.fromJson({'id': '1', 'patient_id': '1'}),
        throwsFormatException,
      );
    });
  });

  group('กิจกรรม', () {
    test('กิจกรรมในชุมชนเดียวกันขึ้นก่อน แล้วเรียงตามเวลา', () async {
      final list = await backend.api.fetchActivities(
        community: 'ชุมชนบ้านสวนสุข',
      );
      expect(list.map((a) => a.id), ['1', '2', '3']);
      expect(list.first.name, 'เดินช้าในสวนยามเช้า');
      expect(list.first.intensityThai, 'เบา');
      expect(list.last.isFull, isTrue);
    });

    test('กิจกรรมที่เริ่มไปแล้ว ไม่แสดง (สมัครไม่ได้)', () async {
      backend.activities['9'] = {
        'id': '9',
        'title': 'รำไทเก๊ก · บ้านสวนสุข',
        'starts_at': DateTime.now()
            .subtract(const Duration(days: 1))
            .toUtc()
            .toIso8601String(),
        'capacity': 20,
        'registered_count': 5,
        'location': {'name': 'ชุมชนบ้านสวนสุข'},
      };
      final list = await backend.api.fetchActivities(
        community: 'ชุมชนบ้านสวนสุข',
      );
      expect(list.map((a) => a.id), ['1', '2', '3']);
    });

    test('สมัคร → เพิ่มจำนวนผู้สมัคร 1 คน (PATCH พร้อม title)', () async {
      final saved = await backend.api.joinActivity('1');
      expect(backend.lastPatchBody, {
        'title': 'เดินช้าในสวนยามเช้า · บ้านสวนสุข',
        'registered_count': 13,
      });
      expect(saved.registeredCount, 13);
    });

    test('กิจกรรมเต็ม → แจ้งว่าเต็ม และไม่ส่ง PATCH', () async {
      await expectLater(
        backend.api.joinActivity('3'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('เต็ม'),
          ),
        ),
      );
      expect(backend.lastPatchBody, isNull);
    });

    test('ระบบตอบ 200 แต่ไม่ได้บันทึกจริง → ต้องแจ้งว่าไม่สำเร็จ', () async {
      backend.scenario = 'ignore_write';
      await expectLater(
        backend.api.joinActivity('1'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('อ่านข้อมูลหลายหน้า', () {
    test('มีมากกว่า 100 รายการ → ขอทีละหน้าจนครบ', () async {
      for (var i = 0; i < 150; i++) {
        backend.readings['r$i'] = {
          'id': 'r$i',
          'title': 'ความดัน $i',
          'patient_id': '1',
          'systolic_mmhg': 120,
          'diastolic_mmhg': 80,
          'recorded_at': '2026-10-01T00:00:00Z',
        };
      }
      backend.readings['last'] = {
        'id': 'last',
        'title': 'ความดันล่าสุด',
        'patient_id': '1',
        'systolic_mmhg': 140,
        'diastolic_mmhg': 90,
        'recorded_at': '2026-11-29T00:00:00Z',
      };

      final list = await backend.api.fetchReadings('1');

      expect(backend.listRequests, 2); // หน้า 1 (100) + หน้า 2 (54)
      expect(list.length, 153); // ของคุณมาลี: 2 เดิม + 150 + 1
      expect(list.first.id, 'last'); // รายการท้ายสุด (หน้า 2) ก็ได้มาด้วย
    });
  });
}
