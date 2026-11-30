import 'package:shared_preferences/shared_preferences.dart';

import '../models/patient.dart';

// เก็บข้อมูลไว้ในเครื่อง ปิดแอปแล้วเปิดใหม่ยังอยู่
class LocalStore {
  static const _kId = 'elder_patient_id';
  static const _kName = 'elder_patient_name';
  static const _kAge = 'elder_patient_age';
  static const _kCommunity = 'elder_patient_community';

  // ผู้สูงอายุที่เลือกไว้ (null = ยังไม่เคยเลือก)
  Future<Patient?> loadElder() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_kId);
    final name = prefs.getString(_kName);
    if (id == null || name == null) return null;
    return Patient(
      id: id,
      fullName: name,
      ageYears: prefs.getInt(_kAge),
      community: prefs.getString(_kCommunity),
    );
  }

  Future<void> saveElder(Patient patient) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kId, patient.id);
    await prefs.setString(_kName, patient.fullName);
    if (patient.ageYears != null) {
      await prefs.setInt(_kAge, patient.ageYears!);
    } else {
      await prefs.remove(_kAge);
    }
    if (patient.community != null) {
      await prefs.setString(_kCommunity, patient.community!);
    } else {
      await prefs.remove(_kCommunity);
    }
  }

  // กิจกรรมที่ผู้สูงอายุคนนี้สมัครแล้ว (เก็บ id แยกตามผู้สูงอายุ)
  Future<Set<String>> loadJoinedActivities(String patientId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList('joined_activities_$patientId') ?? []).toSet();
  }

  Future<void> addJoinedActivity(String patientId, String activityId) async {
    final joined = await loadJoinedActivities(patientId)
      ..add(activityId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('joined_activities_$patientId', joined.toList());
  }
}
