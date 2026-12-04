import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:final_project/main.dart';
import 'package:final_project/widgets/status_views.dart';

import 'fake_backend.dart';

late FakeBackend backend;

// ตั้งขนาดจอเหมือนมือถือ แล้วเปิดแอปจนถึงหน้าเลือกโหมด
Future<void> openModeSelect(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(CarePlusApp(api: backend.api));
  expect(find.text('CARE+ Senior'), findsOneWidget);
  await tester.ensureVisible(find.text('เริ่มต้นใช้งาน'));
  await tester.tap(find.text('เริ่มต้นใช้งาน'));
  await tester.pumpAndSettle();
}

Future<void> openElderMode(WidgetTester tester) async {
  await openModeSelect(tester);
  await tester.tap(find.text('ผู้สูงอายุ'));
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  // ListView สร้างเฉพาะส่วนที่ใกล้จอ ถ้ายังไม่เจอให้เลื่อนลงไปหา
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle(); // รอให้เลื่อนเสร็จก่อนค่อยแตะ
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    backend = FakeBackend();
    SharedPreferences.setMockInitialValues(
      {},
    ); // เริ่มแบบยังไม่ได้ตั้งค่าเครื่อง
  });

  testWidgets('หน้าเลือกโหมดมี 2 โหมด และโหมดผู้ดูแลเปิดหน้าตั้งค่าเครื่อง', (
    tester,
  ) async {
    await openModeSelect(tester);

    expect(find.text('ผู้สูงอายุ'), findsOneWidget);
    expect(find.text('ผู้ดูแล'), findsOneWidget);

    await tapAndSettle(tester, find.text('ผู้ดูแล'));
    expect(find.text('ตั้งค่าเครื่องให้ผู้สูงอายุ'), findsOneWidget);
    expect(find.text('เลือกผู้สูงอายุที่จะใช้เครื่องนี้'), findsOneWidget);
  });

  testWidgets(
    'ยังไม่ได้ตั้งค่า: ผู้สูงอายุไม่ต้องเลือกชื่อเอง → ผู้ดูแลตั้งค่า → ยาของฉัน → กดกินยาแล้ว',
    (tester) async {
      await openElderMode(tester);

      // ผู้สูงอายุไม่เห็นรายชื่อคนอื่น เห็นแค่ข้อความให้ผู้ดูแลตั้งค่า
      expect(find.text('ยังไม่ได้ตั้งค่าเครื่อง'), findsOneWidget);
      expect(find.text('มาลี สายใจ'), findsNothing);
      // ในหน้านี้ไม่มีปุ่มให้ผู้สูงอายุกด
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);

      // ผู้ดูแลย้อนกลับไปเลือกโหมดผู้ดูแล แล้วเลือกผู้สูงอายุให้
      await tapAndSettle(tester, find.byTooltip('กลับ'));
      await tapAndSettle(tester, find.text('ผู้ดูแล'));
      await tapAndSettle(tester, find.text('มาลี สายใจ'));
      expect(find.text('ตั้งค่าเรียบร้อย'), findsOneWidget);
      await tapAndSettle(tester, find.text('เปิดโหมดผู้สูงอายุ'));

      // หน้าหลักโหมดผู้สูงอายุ
      expect(find.text('สวัสดี คุณมาลี สายใจ'), findsOneWidget);
      expect(find.textContaining('เปลี่ยนผู้ใช้'), findsNothing);
      for (final menu in [
        'ยาของฉัน',
        'บันทึกสุขภาพ',
        'นัดหมายแพทย์',
        'กิจกรรม',
      ]) {
        expect(find.text(menu), findsOneWidget);
      }

      // ยาของฉัน: เห็นเฉพาะยาของคุณมาลี
      await tapAndSettle(tester, find.text('ยาของฉัน'));
      expect(find.text('แอมโลดิพีน'), findsOneWidget);
      expect(find.text('เมตฟอร์มิน'), findsNothing);
      expect(find.text('วันนี้กินแล้ว 0 จาก 1 รายการ'), findsOneWidget);

      await tapAndSettle(tester, find.text('ยังไม่กินยา'));

      expect(find.textContaining('กินยาแล้ว'), findsOneWidget);
      expect(find.text('ยังไม่กินยา'), findsNothing);
      expect(find.text('วันนี้กินแล้ว 1 จาก 1 รายการ'), findsOneWidget);
      expect(backend.medications['1']!['last_taken_at'], isNotNull);
    },
  );

  testWidgets('เปิดแอปใหม่ จำผู้สูงอายุที่ตั้งไว้ เข้าหน้าหลักได้เลย', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '2',
      'elder_patient_name': 'สมชาย แก้วใส',
    });
    await openElderMode(tester);

    expect(find.text('ยังไม่ได้ตั้งค่าเครื่อง'), findsNothing);
    expect(find.text('สวัสดี คุณสมชาย แก้วใส'), findsOneWidget);
  });

  testWidgets('ผู้ดูแลตั้งค่าครั้งแรก แล้วไปหน้าสรุปได้', (tester) async {
    await openModeSelect(tester);
    await tapAndSettle(tester, find.text('ผู้ดูแล'));
    await tapAndSettle(tester, find.text('มาลี สายใจ'));
    await tapAndSettle(tester, find.text('ไปหน้าสรุปของผู้ดูแล'));

    expect(find.text('ภาพรวมสุขภาพประจำวัน'), findsOneWidget);
    expect(find.text('คุณมาลี สายใจ'), findsOneWidget);
    // ยาวันนี้: บรรทัดแรกชื่อยา บรรทัดสองสถานะ
    expect(find.text('แอมโลดิพีน'), findsOneWidget);
    expect(find.text('ยังไม่กินยา'), findsOneWidget);
    for (final text in [
      '124/78 mmHg',
      'ชีพจร 72 ครั้ง/นาที',
      'แผนกเวชศาสตร์ครอบครัว',
      'ยังไม่ได้สมัครกิจกรรม',
    ]) {
      await tester.scrollUntilVisible(
        find.text(text),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('ตั้งค่าไว้แล้ว: เข้าหน้าสรุปเลย และเปลี่ยนผู้สูงอายุได้', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '2',
      'elder_patient_name': 'สมชาย แก้วใส',
    });
    await openModeSelect(tester);
    await tapAndSettle(tester, find.text('ผู้ดูแล'));

    expect(find.text('ภาพรวมสุขภาพประจำวัน'), findsOneWidget);
    expect(find.text('คุณสมชาย แก้วใส'), findsOneWidget);
    // เอากล่อง "ต้องดูแล" ออกแล้ว
    expect(find.textContaining('ต้องดูแล'), findsNothing);
    expect(find.text('เมตฟอร์มิน'), findsOneWidget);

    await tapAndSettle(tester, find.text('เปลี่ยนผู้สูงอายุของเครื่องนี้'));
    expect(
      find.textContaining('ตอนนี้ตั้งไว้ให้คุณสมชาย แก้วใส'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('มาลี สายใจ'));
    await tapAndSettle(tester, find.text('ไปหน้าสรุปของผู้ดูแล'));
    expect(find.text('ภาพรวมสุขภาพประจำวัน'), findsOneWidget);
    expect(find.text('คุณมาลี สายใจ'), findsOneWidget);
  });

  testWidgets('หน้าสรุป: API ขัดข้อง → แจ้งและลองใหม่ได้', (tester) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
    });
    backend.scenario = 'server_error';
    await openModeSelect(tester);
    await tapAndSettle(tester, find.text('ผู้ดูแล'));
    expect(find.text('โหลดข้อมูลไม่สำเร็จ'), findsOneWidget);

    backend.scenario = 'success';
    await tapAndSettle(tester, find.text('ลองใหม่'));
    expect(find.text('ภาพรวมสุขภาพประจำวัน'), findsOneWidget);
    expect(find.text('คุณมาลี สายใจ'), findsOneWidget);
  });

  testWidgets(
    'หน้าสรุป: ยาโหลดไม่ได้ → แจ้งเฉพาะการ์ดยา ส่วนอื่นแสดงปกติ และลองใหม่เฉพาะส่วนนั้นได้',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'elder_patient_id': '1',
        'elder_patient_name': 'มาลี สายใจ',
      });
      backend.failingResources = {'medications'};
      await openModeSelect(tester);
      tester.view.physicalSize = const Size(
        1080,
        6000,
      ); // จอสูง เห็นครบทุกการ์ด
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('ผู้ดูแล'));

      // ไม่ใช่หน้าแจ้งข้อผิดพลาดทั้งหน้า
      expect(find.text('โหลดข้อมูลไม่สำเร็จ'), findsNothing);
      expect(find.text('คุณมาลี สายใจ'), findsOneWidget);
      // แจ้งเฉพาะการ์ดยา (1 จุด)
      expect(find.text('โหลดข้อมูลส่วนนี้ไม่สำเร็จ'), findsOneWidget);
      expect(find.textContaining('แอมโลดิพีน'), findsNothing);
      // ส่วนที่โหลดได้ยังแสดงตามปกติ
      expect(find.text('124/78 mmHg'), findsOneWidget);

      backend.failingResources = {};
      await tapAndSettle(tester, find.text('ลองใหม่'));
      expect(find.text('โหลดข้อมูลส่วนนี้ไม่สำเร็จ'), findsNothing);
      expect(find.textContaining('แอมโลดิพีน'), findsOneWidget);
      expect(find.text('124/78 mmHg'), findsOneWidget);
    },
  );

  testWidgets(
    'หน้าสรุป: ยาและความดันโหลดไม่ได้ → แจ้งแค่ 2 การ์ด ส่วนอื่นยังอยู่',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'elder_patient_id': '1',
        'elder_patient_name': 'มาลี สายใจ',
      });
      backend.failingResources = {'medications', 'readings'};
      await openModeSelect(tester);
      tester.view.physicalSize = const Size(
        1080,
        6000,
      ); // จอสูง เห็นครบทุกการ์ด
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('ผู้ดูแล'));

      expect(find.text('โหลดข้อมูลไม่สำเร็จ'), findsNothing);
      expect(find.text('โหลดข้อมูลส่วนนี้ไม่สำเร็จ'), findsNWidgets(2));
      expect(find.text('คุณมาลี สายใจ'), findsOneWidget);
      expect(find.text('ลองใหม่'), findsNWidgets(2));
    },
  );

  testWidgets('API ขัดข้อง → แจ้งและกดลองใหม่ได้', (tester) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
    });
    await openElderMode(tester);

    backend.scenario = 'server_error';
    await tapAndSettle(tester, find.text('ยาของฉัน'));
    expect(find.text('โหลดข้อมูลไม่สำเร็จ'), findsOneWidget);
    expect(find.textContaining('req-test-1'), findsOneWidget);

    backend.scenario = 'success';
    await tapAndSettle(tester, find.text('ลองใหม่'));
    expect(find.text('แอมโลดิพีน'), findsOneWidget);
  });

  testWidgets('ไม่มีรายการยา → บอกว่าไม่มี และมีปุ่มโหลดใหม่', (tester) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
    });
    await openElderMode(tester);

    backend.scenario = 'empty';
    await tapAndSettle(tester, find.text('ยาของฉัน'));
    expect(find.text('ยังไม่มีรายการยา'), findsOneWidget);
    // ปุ่มโหลดใหม่ในหน้า (นอกจากปุ่มในแถบด้านบน)
    expect(
      find.descendant(
        of: find.byType(MessageView),
        matching: find.text('โหลดใหม่'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('บันทึกไม่สำเร็จ → แจ้ง และปุ่มยังกดใหม่ได้', (tester) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
    });
    await openElderMode(tester);
    await tapAndSettle(tester, find.text('ยาของฉัน'));

    backend.scenario = 'ignore_write';
    await tapAndSettle(tester, find.text('ยังไม่กินยา'));

    expect(find.textContaining('บันทึกไม่สำเร็จ'), findsOneWidget);
    expect(find.text('ยังไม่กินยา'), findsOneWidget);
    expect(find.textContaining('กินยาแล้ว'), findsNothing);
  });

  group('บันทึกสุขภาพ', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        'elder_patient_id': '1',
        'elder_patient_name': 'มาลี สายใจ',
      });
    });

    testWidgets('เห็นค่าความดันของตัวเอง แล้วบันทึกค่าใหม่ได้', (tester) async {
      await openElderMode(tester);
      await tapAndSettle(tester, find.text('บันทึกสุขภาพ'));

      expect(find.text('ความดันของคุณมาลี'), findsOneWidget);
      expect(find.text('124/78'), findsOneWidget); // ล่าสุด
      // ตัวหนังสือใหญ่ขึ้น ค่าครั้งก่อนอยู่ด้านล่าง เลื่อนลงไปดู แล้วเลื่อนกลับขึ้นมา
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('118/74'),
        200,
        scrollable: list,
      );
      expect(find.text('118/74'), findsOneWidget); // ครั้งก่อน
      expect(find.text('132/82'), findsNothing); // ของคุณสมชาย
      await tester.scrollUntilVisible(
        find.text('ความดันของคุณมาลี'),
        -200,
        scrollable: list,
      );

      await tapAndSettle(tester, find.text('บันทึกความดันใหม่'));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '135');
      await tester.enterText(fields.at(1), '88');
      await tapAndSettle(tester, find.text('บันทึก'));

      expect(find.text('135/88'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ความดันของคุณมาลี'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ความดันของคุณมาลี'), findsOneWidget);
      // ไม่มีแถบแจ้งเตือนด้านล่างแล้ว
      expect(find.byType(SnackBar), findsNothing);
      expect(backend.lastPostBody!['systolic_mmhg'], 135);
    });

    testWidgets('กรอกไม่ครบหรือผิด → แจ้ง และไม่ส่งไป API', (tester) async {
      await openElderMode(tester);
      await tapAndSettle(tester, find.text('บันทึกสุขภาพ'));
      await tapAndSettle(tester, find.text('บันทึกความดันใหม่'));

      await tapAndSettle(tester, find.text('บันทึก'));
      expect(find.text('กรุณากรอกตัวเลข'), findsNWidgets(2));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '80');
      await tester.enterText(fields.at(1), '90');
      await tapAndSettle(tester, find.text('บันทึก'));
      expect(find.text('ความดันตัวบนต้องมากกว่าตัวล่าง'), findsOneWidget);
      expect(backend.lastPostBody, isNull);
    });

    testWidgets('บันทึกไม่สำเร็จ → แจ้ง และค่าที่กรอกยังอยู่', (tester) async {
      await openElderMode(tester);
      await tapAndSettle(tester, find.text('บันทึกสุขภาพ'));
      await tapAndSettle(tester, find.text('บันทึกความดันใหม่'));

      backend.scenario = 'ignore_write';
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '135');
      await tester.enterText(fields.at(1), '88');
      await tapAndSettle(tester, find.text('บันทึก'));

      expect(find.textContaining('บันทึกไม่สำเร็จ'), findsOneWidget);
      expect(find.text('135'), findsOneWidget);
      expect(find.text('บันทึก'), findsOneWidget);
    });
  });

  testWidgets('นัดหมายแพทย์: เห็นนัดของตัวเอง อีกกี่วัน และสิ่งที่ต้องเตรียม', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
    });
    await openElderMode(tester);
    await tapAndSettle(tester, find.text('นัดหมายแพทย์'));

    expect(find.text('นัดหมายของคุณมาลี'), findsOneWidget);
    expect(find.text('อีก 3 วัน'), findsOneWidget);
    expect(find.text('นัดติดตามสุขภาพผู้สูงอายุ'), findsOneWidget);
    expect(find.text('แผนกเวชศาสตร์ครอบครัว'), findsOneWidget);
    expect(find.text('บัตรประชาชน'), findsOneWidget);
    expect(find.text('นัดประเมินการเคลื่อนไหว'), findsNothing); // ของคุณสมชาย

    // นัดที่ผ่านไปแล้วอยู่ล่างสุด และไม่ต้องแสดงสิ่งที่ต้องเตรียม
    await tester.scrollUntilVisible(
      find.text('ผ่านไปแล้ว'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ผ่านไปแล้ว'), findsOneWidget);
    expect(find.text('ผลเลือดเก่า'), findsNothing);
  });

  testWidgets('กิจกรรม: ใกล้บ้านขึ้นก่อน สมัครได้ และจำไว้ในเครื่อง', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
      'elder_patient_community': 'ชุมชนบ้านสวนสุข',
    });
    await openElderMode(tester);
    await tapAndSettle(tester, find.text('กิจกรรม'));

    expect(find.text('ใกล้บ้านคุณ'), findsOneWidget);
    expect(find.text('เดินช้าในสวนยามเช้า'), findsOneWidget);
    expect(find.text('สมัครแล้ว 12 จาก 20 คน'), findsOneWidget);

    // กดสมัคร แล้วกดยกเลิกในกล่องยืนยัน → ไม่ส่งอะไรไป
    await tapAndSettle(tester, find.text('สมัครเข้าร่วม').first);
    await tapAndSettle(tester, find.text('ยกเลิก'));
    expect(backend.lastPatchBody, isNull);

    // กดสมัครจริง
    await tapAndSettle(tester, find.text('สมัครเข้าร่วม').first);
    await tapAndSettle(tester, find.text('สมัคร'));
    expect(find.text('คุณสมัครแล้ว'), findsOneWidget);
    expect(find.text('สมัครแล้ว 13 จาก 20 คน'), findsOneWidget);

    // ออกแล้วเข้าใหม่ ยังจำได้ว่าสมัครแล้ว
    await tapAndSettle(tester, find.byTooltip('กลับ'));
    await tapAndSettle(tester, find.text('กิจกรรม'));
    expect(find.text('คุณสมัครแล้ว'), findsOneWidget);

    // กิจกรรมที่เต็มแล้ว ไม่มีปุ่มสมัคร
    await tester.scrollUntilVisible(
      find.text('เต็มแล้ว'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('เต็มแล้ว'), findsOneWidget);
  });

  testWidgets('แถบด้านบนมีปุ่มกลับ และไม่มีปุ่มโหลดใหม่ (4 หน้าฟีเจอร์)', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
    });
    await openElderMode(tester);
    await tapAndSettle(tester, find.text('ยาของฉัน'));
    expect(find.text('แอมโลดิพีน'), findsOneWidget);

    // ไม่มีปุ่มโหลดใหม่ที่มุมขวาบนแล้ว
    expect(find.byTooltip('โหลดใหม่'), findsNothing);

    // กลับ: กลับมาหน้าหลัก
    await tapAndSettle(tester, find.byTooltip('กลับ'));
    expect(find.text('สวัสดี คุณมาลี สายใจ'), findsOneWidget);
  });

  testWidgets('ลากหน้าจอลงเพื่อโหลดใหม่ ได้แม้เนื้อหาสั้น', (tester) async {
    SharedPreferences.setMockInitialValues({
      'elder_patient_id': '1',
      'elder_patient_name': 'มาลี สายใจ',
    });
    await openElderMode(tester);
    await tapAndSettle(tester, find.text('ยาของฉัน'));
    expect(find.text('แอสไพริน'), findsNothing);

    // มียาใหม่เข้าระบบ แล้วลากลงเพื่อโหลดใหม่
    backend.medications['3'] = {
      'id': '3',
      'title': 'ยาใหม่',
      'patient_id': '1',
      'medicine_label': 'แอสไพริน',
    };
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 400));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('แอสไพริน'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('แอสไพริน'), findsOneWidget);
  });
}
