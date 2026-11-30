// ค่าตั้งต้นของการเชื่อม API
// เปลี่ยนตอนรันได้ด้วย --dart-define=TEAM_ID=... และ --dart-define=API_BASE_URL=...
class AppConfig {
  static const String teamId = String.fromEnvironment(
    'TEAM_ID',
    defaultValue: 'team-2569-0009',
  );
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://buapi.gamification.in.th',
  );
}
