import 'package:flutter/material.dart';

import '../models/patient.dart';
import '../services/elder_api.dart';
import '../services/local_store.dart';
import '../widgets/care_app_bar.dart';
import '../widgets/status_views.dart';
import 'elder_home_screen.dart';

// ประตูเข้าโหมดผู้สูงอายุ: ผู้ดูแลตั้งค่าเครื่องไว้แล้ว → หน้าหลัก, ยังไม่ได้ตั้ง → บอกให้ผู้ดูแลตั้งค่าก่อน
class ElderGate extends StatefulWidget {
  final ElderApi api;
  final LocalStore store;

  const ElderGate({super.key, required this.api, required this.store});

  @override
  State<ElderGate> createState() => _ElderGateState();
}

class _ElderGateState extends State<ElderGate> {
  bool _loading = true;
  Patient? _patient;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final saved = await widget.store.loadElder();
    if (!mounted) return;
    setState(() {
      _patient = saved;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingView());

    final patient = _patient;
    if (patient == null) {
      return Scaffold(
        appBar: const CareAppBar(title: 'โหมดผู้สูงอายุ'),
        body: SafeArea(
          // หน้านี้ผู้สูงอายุกดอะไรไม่ได้ ให้ผู้ดูแลไปตั้งค่าที่โหมดผู้ดูแลเอง
          child: const MessageView(
            icon: Icons.manage_accounts_rounded,
            title: 'ยังไม่ได้ตั้งค่าเครื่อง',
            detail: 'ติดต่อผู้ดูแล',
          ),
        ),
      );
    }
    return ElderHomeScreen(
      api: widget.api,
      store: widget.store,
      patient: patient,
    );
  }
}
