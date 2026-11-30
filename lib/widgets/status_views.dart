import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';

// หน้าจอระหว่างโหลดข้อมูล
class LoadingView extends StatelessWidget {
  final String message;
  const LoadingView({super.key, this.message = 'กำลังโหลดข้อมูล...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(message, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

// หน้าจอแจ้งสถานะ (ผิดพลาด / ไม่มีข้อมูล) พร้อมปุ่มให้ทำต่อ
// ไม่ส่ง buttonText/onPressed = แสดงแค่ข้อความ ไม่มีปุ่ม
class MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? detail;
  final String? requestId;
  final String? buttonText;
  final VoidCallback? onPressed;

  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.requestId,
    this.buttonText,
    this.onPressed,
  });

  // ใช้ตอนเรียก API ไม่สำเร็จ
  factory MessageView.error(Object error, {required VoidCallback onRetry}) {
    return MessageView(
      icon: Icons.cloud_off_rounded,
      title: 'โหลดข้อมูลไม่สำเร็จ',
      detail: error is ApiException
          ? error.message
          : 'เกิดข้อผิดพลาด กรุณาลองใหม่',
      requestId: error is ApiException ? error.requestId : null,
      buttonText: 'ลองใหม่',
      onPressed: onRetry,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (requestId != null) ...[
              const SizedBox(height: 8),
              Text(
                'รหัสอ้างอิง: $requestId',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ),
            ],
            if (buttonText != null && onPressed != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onPressed,
                icon: const Icon(Icons.refresh_rounded, size: 28),
                label: Text(buttonText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
