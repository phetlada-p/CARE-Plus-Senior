import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

// ข้อผิดพลาดจาก API พร้อมข้อความภาษาไทยที่แสดงให้ผู้ใช้ได้เลย
class ApiException implements Exception {
  final String message;
  final String? requestId; // X-Request-ID ใช้อ้างอิงกับอาจารย์

  ApiException(this.message, {this.requestId});

  @override
  String toString() => message;
}

// ตัวกลางเรียก API: ใส่ X-Team-ID ทุกคำขอ, จำกัดเวลา, ถอดภาษาไทย และแปลง error เป็นข้อความไทย
class ApiClient {
  final http.Client _http;
  final String baseUrl;
  final String teamId;

  static const Duration timeout = Duration(seconds: 20);

  ApiClient({
    http.Client? httpClient,
    this.baseUrl = AppConfig.apiBaseUrl,
    this.teamId = AppConfig.teamId,
  }) : _http = httpClient ?? http.Client();

  Map<String, String> get _headers => {
    'X-Team-ID': teamId,
    'Content-Type': 'application/json',
  };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl/api/v1/$path').replace(queryParameters: query);

  // ระบบให้ได้ครั้งละไม่เกิน 100 รายการ
  static const int pageSize = 100;
  static const int maxPages = 50; // กันวนไม่จบ ถ้าระบบตอบผิดปกติ

  // อ่านรายการทั้งหมด: ขอทีละหน้า (page=1, 2, ...) จนได้ครบตาม meta.total
  Future<List<Object?>> getList(String path) async {
    final all = <Object?>[];
    for (var page = 1; page <= maxPages; page++) {
      final body = await _send(
        () => _http.get(
          _uri(path, {'limit': '$pageSize', 'page': '$page'}),
          headers: _headers,
        ),
      );
      final data = body['data'];
      if (data is! List) throw _badFormat();
      all.addAll(data);

      final meta = body['meta'];
      final total = meta is Map ? meta['total'] : null;
      // หยุดเมื่อ: หน้านี้ว่าง / ไม่บอกจำนวนทั้งหมด / ได้ครบแล้ว
      if (data.isEmpty || total is! int || all.length >= total) break;
    }
    return all;
  }

  // อ่านรายการเดียวตาม id
  Future<Map<String, dynamic>> getItem(String path) async {
    final body = await _send(() => _http.get(_uri(path), headers: _headers));
    return _dataObject(body);
  }

  // แก้ไขเฉพาะฟิลด์ที่ส่งไป (ต้องมี title เสมอ)
  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> fields,
  ) async {
    final body = await _send(
      () =>
          _http.patch(_uri(path), headers: _headers, body: jsonEncode(fields)),
    );
    return _dataObject(body);
  }

  // เพิ่มรายการใหม่ (ต้องมี title เสมอ) ระบบจะสร้าง id ให้
  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> fields,
  ) async {
    final body = await _send(
      () => _http.post(_uri(path), headers: _headers, body: jsonEncode(fields)),
    );
    return _dataObject(body);
  }

  Map<String, dynamic> _dataObject(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map<String, dynamic>) throw _badFormat();
    return data;
  }

  ApiException _badFormat() =>
      ApiException('ข้อมูลจากระบบผิดรูปแบบ กรุณาลองใหม่');

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    final http.Response res;
    try {
      res = await request().timeout(timeout);
    } on TimeoutException {
      throw ApiException('ระบบตอบช้าเกินไป กรุณาลองใหม่');
    } catch (_) {
      throw ApiException('เชื่อมต่อระบบไม่ได้ ตรวจสอบอินเทอร์เน็ตแล้วลองใหม่');
    }

    final requestId = res.headers['x-request-id'];

    // ถอดรหัสด้วย UTF-8 เพื่อให้ภาษาไทยไม่เพี้ยน และไม่ให้แอปล่มถ้า JSON เสีย
    Object? body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_messageFor(res.statusCode), requestId: requestId);
    }
    if (body is! Map<String, dynamic>) {
      throw ApiException(
        'ข้อมูลจากระบบผิดรูปแบบ กรุณาลองใหม่',
        requestId: requestId,
      );
    }
    return body;
  }

  String _messageFor(int status) {
    if (status == 401 || status == 403) {
      return 'Team ID ไม่ถูกต้อง หรือกลุ่มยังไม่ได้ลงทะเบียน';
    }
    if (status == 404) return 'ไม่พบข้อมูลนี้ในระบบ';
    if (status == 429) return 'ใช้งานถี่เกินไป กรุณารอสักครู่แล้วลองใหม่';
    if (status >= 500) return 'ระบบขัดข้องชั่วคราว กรุณาลองใหม่';
    return 'เกิดข้อผิดพลาด (รหัส $status) กรุณาลองใหม่';
  }
}
