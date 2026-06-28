import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';

/// Returns a back button for AppBar that:
/// - Pops route when Navigator.canPop
/// - Switches to Home tab (index 0) when no route to pop (e.g. from bottom nav)
Widget buildAppBarBackButton({
  BuildContext? context,
  Color? iconColor,
  VoidCallback? onPressed,
}) {
  return IconButton(
    icon: Icon(
      Icons.arrow_back_ios_new,
      size: 20,
      color: iconColor ?? Colors.black,
    ),
    padding: const EdgeInsets.all(12),
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    onPressed: onPressed ??
        () {
          final ctx = context ?? Get.context;
          if (ctx == null) return;
          if (Navigator.of(ctx).canPop()) {
            Navigator.of(ctx).pop();
          } else {
            try {
              ctx.read<BottomNavProvider>().changeIndex(0);
            } catch (_) {
              Get.back();
            }
          }
        },
  );
}

/// Simple back that always pops - use when screen is always pushed
Widget buildAppBarPopBackButton({
  Color? iconColor,
  VoidCallback? onPressed,
}) {
  return IconButton(
    icon: Icon(
      Icons.arrow_back_ios_new,
      size: 20,
      color: iconColor ?? Colors.black,
    ),
    padding: const EdgeInsets.all(12),
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    onPressed: onPressed ?? () => Get.back(),
  );
}
