// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:lottie/lottie.dart';
// import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/new_map_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/push_notification.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class Permission_screen extends StatefulWidget {
  const Permission_screen({super.key});

  @override
  State<Permission_screen> createState() => _Permission_screenState();
}

class _Permission_screenState extends State<Permission_screen> {
  @override
  void initState() {
    getdata();

    super.initState();
    // notification();
  }

  var decodeUid;
  getdata() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    if (uid == null || uid.isEmpty) {
      print("DECODADE DATA FOR LOGIN ID :- (no userLogin in prefs)");
      return;
    }
    decodeUid = jsonDecode(uid);
    print("DECODADE DATA FOR LOGIN ID :- ${decodeUid["id"]}");
  }

  LocationPermission? permission;
  Future getLocation() async {
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      return;
    }

    if (permission == LocationPermission.denied) {
      // User denied but can still ask again next time
      Get.offAll(BottomNavBarScreen());
      return;
    }

    // Location granted — request precise accuracy on iOS 14+
    final accuracy = await Geolocator.getLocationAccuracy();
    if (accuracy == LocationAccuracyStatus.reduced) {
      await Geolocator.requestTemporaryFullAccuracy(
        purposeKey: 'PoolPalPreciseLocation',
      );
    }

    // Request notification permission
    final notifStatus = await Permission.notification.request();
    if (notifStatus.isPermanentlyDenied || notifStatus.isDenied) {
      // Show dialog guiding to settings
      if (mounted) {
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Text('Enable Notifications'.tr),
            content: Text(
              'Turn on notifications to get ride updates, captain alerts, and offers. You can enable this in settings.'.tr,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Skip'.tr),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  openAppSettings();
                },
                child: Text('Open Settings'.tr),
              ),
            ],
          ),
        );
      }
    }
    initPlatformState();
    Get.offAll(BottomNavBarScreen());
  }

  Future notification() async {
    await Permission.notification.request();
  }

  ColorNotifier notifier = ColorNotifier();
  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // Location icon with gradient background
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF6C945), Color(0xFFE7BA34)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE7BA34).withValues(alpha: 0.3),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 36),

              // Title
              Text(
                "Enable Location".tr,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: const Color(0xFF1A1A1A),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  height: 1.15,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              // Subtitle
              Text(
                "We need your location to find nearby captains and set your pickup point accurately."
                    .tr,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: Colors.grey.shade500,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                  letterSpacing: -0.2,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 40),

              // Steps
              _buildStep(
                icon: Icons.my_location_rounded,
                title: "Accurate Pickup".tr,
                subtitle: "Set your exact pickup location".tr,
              ),
              const SizedBox(height: 16),
              _buildStep(
                icon: Icons.directions_car_rounded,
                title: "Find Nearby Captains".tr,
                subtitle: "See available rides around you".tr,
              ),
              const SizedBox(height: 16),
              _buildStep(
                icon: Icons.timer_rounded,
                title: "Faster Booking".tr,
                subtitle: "Skip manual address entry".tr,
              ),

              const Spacer(flex: 3),

              // Allow button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => getLocation(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A1A1A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    "Allow Location Access".tr,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Skip button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: TextButton(
                  onPressed: () => Get.offAll(BottomNavBarScreen()),
                  style: TextButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade200, width: 1.5),
                    ),
                  ),
                  child: Text(
                    "Enter Pickup Manually".tr,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1A1A1A),
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 32.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFFE7BA34)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A1A1A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: Colors.grey.shade500,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
