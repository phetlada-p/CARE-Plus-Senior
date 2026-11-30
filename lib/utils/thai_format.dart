// แปลงวันที่เป็นภาษาไทย เช่น "วันจันทร์ที่ 30 พฤศจิกายน 2569" (ปี พ.ศ. = ค.ศ. + 543)
String thaiDate(DateTime date) {
  const days = [
    'จันทร์',
    'อังคาร',
    'พุธ',
    'พฤหัสบดี',
    'ศุกร์',
    'เสาร์',
    'อาทิตย์',
  ];
  const months = [
    'มกราคม',
    'กุมภาพันธ์',
    'มีนาคม',
    'เมษายน',
    'พฤษภาคม',
    'มิถุนายน',
    'กรกฎาคม',
    'สิงหาคม',
    'กันยายน',
    'ตุลาคม',
    'พฤศจิกายน',
    'ธันวาคม',
  ];
  final day = days[date.weekday - 1]; // weekday: จันทร์ = 1 ... อาทิตย์ = 7
  final month = months[date.month - 1];
  return 'วัน$dayที่ ${date.day} $month ${date.year + 543}';
}

// วันที่แบบสั้น เช่น "8 พ.ย. 2569" ตามเวลาของเครื่อง
String thaiShortDate(DateTime date) {
  const months = [
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];
  final d = date.toLocal();
  return '${d.day} ${months[d.month - 1]} ${d.year + 543}';
}

// แปลงเวลาเป็น "08:15 น." ตามเวลาของเครื่อง
String thaiTime(DateTime time) {
  final t = time.toLocal();
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  return '$hh:$mm น.';
}

// เช็กว่า 2 เวลาอยู่ในวันเดียวกัน (ตามเวลาของเครื่อง)
bool isSameDay(DateTime a, DateTime b) {
  final x = a.toLocal();
  final y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
