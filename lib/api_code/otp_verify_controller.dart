import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/calculate_api_controller.dart';
import 'package:poolpal/api_code/login_controller.dart';
import 'package:poolpal/api_code_goods/auth_local_storage.dart';
import 'package:poolpal/api_code_goods/notification_service.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/permisiion_screen.dart';
import 'package:poolpal/auth_screen/personal_details.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/utills/token_manager.dart';

class OtpVerifyController extends GetxController {
  // TextField controller
  final otpController = TextEditingController();

  // Observables
  var isLoading = false.obs;
  var isResendEnabled = false.obs;
  var secondsRemaining = 30.obs; // initial countdown

  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    _startTimer();
  }

  @override
  void onClose() {
    otpController.dispose();
    _timer?.cancel();
    super.onClose();
  }

  /// ✅ Start resend countdown
  void _startTimer() {
    secondsRemaining.value = 30;
    isResendEnabled.value = false;
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsRemaining.value > 0) {
        secondsRemaining.value--;
      } else {
        isResendEnabled.value = true;
        timer.cancel();
      }
    });
  }

  LocationPermission? permission;

  /// ✅ Verify OTP API
  Future<void> verifyOtp({required String phone}) async {
    // if (otpController.text.trim().isEmpty) {
    //      snackbar(context: context, text: "Please enter OTP");
    //   return;
    // }

    isLoading.value = true;
    try {
      Map<String, String> userHeader = {"Accept": "application/json"};

      final response = await ApiHandler.post(
        "${Config.baseurl}otp_verify",
        context: Get.context,
        headers: userHeader,
        body: {
          "phoneno": phone,
          "otp": otpController.text.trim(),
          "device_id": await AuthLocalStorage.getDeviceId(),
          "fcm_token": await AuthLocalStorage.getFirebaseFcmToken(),
        },
        showErrorSnackbar: false,
      );

      if (response.success && response.data != null) {
        var data = response.data;
        permission = await Geolocator.checkPermission();

        SharedPreferences preferences = await SharedPreferences.getInstance();
        preferences.setString("userLogin", jsonEncode(data["customer_data"]));

        // Store JWT tokens
        if (data["access_token"] != null && data["refresh_token"] != null) {
          await TokenManager.saveTokens(
            accessToken: data["access_token"],
            refreshToken: data["refresh_token"],
          );
        }

        print('............Notofication ...............');
        NotificationService().initNotifications;

        if (data['customer_data']["name"] == null ||
            data['customer_data']["name"].toString().isEmpty) {
          // User has no name → take to Personal Details
          // Do NOT mark as logged-in yet; signup_controller will do that after details are filled
          Get.offAll(() => PersonalDetailsScreen(
                phone: phone,
              ));
        } else if (permission == LocationPermission.denied) {
          loginSharedPreferencesSet(false);
          // If no location permission
          Get.offAll(const Permission_screen());
        } else {
          loginSharedPreferencesSet(false);
          // User already has name → go to main Map
          Get.offAll(BottomNavBarScreen(
          ));
        }

        // ✅ Success
        showToastForDuration("OTP Verified", 1);
        // Navigate or save token
      } else {
        showToastForDuration("Invalid OTP", 1);
      }
    } catch (e, s) {
      print(e);
      print(s);
      showToastForDuration(e.toString(), 1);
    } finally {
      isLoading.value = false;
    }
  }

  /// ✅ Resend OTP API
  Future<void> resendOtp({required String phone, String appSignature = ''}) async {
    if (!isResendEnabled.value) return;

    // isLoading.value = true;
    try {
      final body = <String, dynamic>{"phoneno": phone};
      if (appSignature.isNotEmpty) {
        body["app_signature"] = appSignature;
      }

      final response = await ApiHandler.post(
        Config.baseurl + Config.msgapi,
        context: Get.context,
        body: body,
        showErrorSnackbar: false,
      );

      if (response.success) {
        showAppToast("OTP resent successfully");
        _startTimer(); // restart countdown
      } else {
        showAppToast("Unable to resend OTP");
      }
    } catch (e) {
      showAppToast(e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
