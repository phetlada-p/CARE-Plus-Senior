import 'package:final_project/utils/thai_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('แปลงวันที่เป็นภาษาไทย ปี พ.ศ.', () {
    expect(thaiDate(DateTime(2026, 11, 30)), 'วันจันทร์ที่ 30 พฤศจิกายน 2569');
    expect(thaiDate(DateTime(2026, 12, 6)), 'วันอาทิตย์ที่ 6 ธันวาคม 2569');
  });

  test('แปลงเวลาเป็น "ชม:นาที น."', () {
    expect(thaiTime(DateTime(2026, 11, 30, 8, 5)), '08:05 น.');
  });

  test('isSameDay เทียบเฉพาะวัน', () {
    expect(
      isSameDay(DateTime(2026, 11, 30, 1), DateTime(2026, 11, 30, 23)),
      isTrue,
    );
    expect(isSameDay(DateTime(2026, 11, 30), DateTime(2026, 12, 1)), isFalse);
  });
}
