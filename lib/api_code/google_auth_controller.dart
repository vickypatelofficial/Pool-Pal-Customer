import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/permisiion_screen.dart';
import 'package:poolpal/auth_screen/personal_details.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/api_code_goods/auth_local_storage.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/utills/token_manager.dart';
import 'login_controller.dart';

class GoogleAuthController extends GetxController {
  final RxBool isLoading = false.obs;

  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  Future<void> signInWithGoogle(BuildContext context) async {
    // Only supported on Android
    if (!Platform.isAndroid) {
      showAppToast('Google Sign-In is only available on Android');
      return;
    }

    isLoading.value = true;
    try {
      // Sign out first so the account picker always shows
      await _googleSignIn.signOut();

      // Trigger Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled the sign-in
        isLoading.value = false;
        return;
      }

      // Get authentication details
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create Firebase credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      // Get the Firebase ID token to send to backend
      final String? idToken =
          await userCredential.user?.getIdToken();

      if (idToken == null) {
        showAppToast('Failed to get authentication token');
        isLoading.value = false;
        return;
      }

      // Call backend API
      await _callGoogleAuthApi(
        context: context,
        idToken: idToken,
        email: googleUser.email,
        name: googleUser.displayName ?? '',
      );
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      showAppToast('Google Sign-In failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _callGoogleAuthApi({
    required BuildContext context,
    required String idToken,
    required String email,
    required String name,
  }) async {
    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json",
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.googleAuth,
      context: context,
      headers: userHeader,
      body: jsonEncode({
        "id_token": idToken,
        "device_id": await AuthLocalStorage.getDeviceId(),
        "fcm_token": await AuthLocalStorage.getFirebaseFcmToken(),
      }),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      showAppToast('Something went wrong. Please try again.');
      return;
    }

    var data = response.data;

    // Save customer data
    SharedPreferences preferences = await SharedPreferences.getInstance();
    preferences.setString("userLogin", jsonEncode(data["customer_data"]));

    // Store JWT tokens
    if (data["access_token"] != null && data["refresh_token"] != null) {
      await TokenManager.saveTokens(
        accessToken: data["access_token"],
        refreshToken: data["refresh_token"],
      );
    }

    if (data["general"] != null && data["general"]["one_app_id"] != null) {
      onesignalkey = data["general"]["one_app_id"];
    }

    final customerData = data["customer_data"];
    final hasPhone = customerData["phone"] != null &&
        customerData["phone"].toString().isNotEmpty;
    final hasName = customerData["name"] != null &&
        customerData["name"].toString().isNotEmpty;

    if (!hasName || !hasPhone) {
      // New Google user or incomplete profile → go to Personal Details
      // Pass Google info so email is pre-filled and readonly
      Get.offAll(() => PersonalDetailsScreen(
            phone: customerData["phone"]?.toString() ?? '',
            googleEmail: email,
            googleName: name,
            isGoogleLogin: true,
          ));
    } else {
      // Existing user with complete profile → go to home
      loginSharedPreferencesSet(false);
      preferences.remove('pending_details_phone');

      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        Get.offAll(const Permission_screen());
      } else {
        Get.offAll(BottomNavBarScreen());
      }
      showAppToast('Welcome back!');
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}
