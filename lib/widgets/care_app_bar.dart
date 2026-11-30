import 'package:flutter/material.dart';

// แถบด้านบนของทุกหน้า: ปุ่ม ← (กลับ) และ ⟳ (โหลดใหม่) แบบไอคอน แต่ใหญ่กว่าปกติ
// ผู้สูงอายุมองเห็นชัดและกดโดนง่าย
class CareAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showRefresh;
  // null = ปุ่มโหลดใหม่กดไม่ได้ชั่วคราว (เช่น กำลังโหลด)
  final VoidCallback? onRefresh;

  const CareAppBar({
    super.key,
    required this.title,
    this.showRefresh = false,
    this.onRefresh,
  });

  static const double _height = 68;
  static const double _iconSize = 38; // ปกติของ Flutter คือ 24

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    // มีหน้าก่อนหน้าให้ย้อนกลับเท่านั้น ถึงจะแสดงปุ่มกลับ
    final canGoBack = Navigator.canPop(context);

    return AppBar(
      toolbarHeight: _height,
      automaticallyImplyLeading: false,
      leadingWidth: canGoBack ? 72 : 0,
      leading: canGoBack
          ? IconButton(
              tooltip: 'กลับ',
              iconSize: _iconSize,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.maybePop(context),
            )
          : null,
      title: Text(title),
      actions: [
        if (showRefresh)
          IconButton(
            tooltip: 'โหลดใหม่',
            iconSize: _iconSize,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: onRefresh,
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}
