import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:poolpal/api_code_goods/notification_service.dart';
import 'package:get/get.dart';
import '../app_screen/map_screen.dart';

Future<void> initPlatformState({context}) async {
  // ✅ Initialize FCM + Local Notifications
  final notificationService = NotificationService();
  await notificationService.initNotifications();

  // ✅ Navigate to MapScreen after notification setup
  Get.offAll(  BottomNavBarScreen(
    // selectvihical: false,
  ));

  debugPrint("✅ Firebase Cloud Messaging initialized successfully.");
}
