import 'package:flutter/material.dart';

import 'screens/caregiver_home_screen.dart';
import 'screens/elder_gate.dart';
import 'screens/mode_select_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/elder_api.dart';
import 'services/local_store.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(CarePlusApp());
}

class CarePlusApp extends StatelessWidget {
  final ElderApi api;
  final LocalStore store;

  // ตอนทดสอบส่ง api ปลอมเข้ามาแทนได้ ไม่ต้องต่ออินเทอร์เน็ต
  CarePlusApp({super.key, ElderApi? api, LocalStore? store})
    : api = api ?? ElderApi(),
      store = store ?? LocalStore();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CARE+ Senior',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/',
      routes: {
        '/': (context) => const WelcomeScreen(),
        '/mode': (context) => const ModeSelectScreen(),
        '/elder': (context) => ElderGate(api: api, store: store),
        '/caregiver': (context) => CaregiverHomeScreen(api: api, store: store),
      },
    );
  }
}
