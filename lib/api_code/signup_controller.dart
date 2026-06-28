import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/api_code_goods/auth_local_storage.dart';
import 'package:poolpal/utills/token_manager.dart';
import '../api_model/sign_up_api_model.dart';
import '../app_screen/map_screen.dart';
import '../app_screen/permisiion_screen.dart';
import '../common_code/common_button.dart';
import 'login_controller.dart';

class SignupController extends GetxController implements GetxService {
  SignupModel? signupModel;
  LocationPermission? permission;
  final RxBool isLoading = false.obs;

  Future signupApi({
    required context,
    required String name,
    String email = '',
    required String ccode,
    required String mobilenumber,
    required String password,
    required String referral_code,
  }) async {
    // ✅ Get logged-in user (id) if exists
    final prefs = await SharedPreferences.getInstance();
    final uidJson = prefs.getString("userLogin");
    int? userId;

    if (uidJson != null) {
      final decodeUid = jsonDecode(uidJson);
      userId = decodeUid['id'];
    }
    isLoading.value = true;
    final deviceId = await AuthLocalStorage.getDeviceId();
    final fcmToken = await AuthLocalStorage.getFirebaseFcmToken();
    Map body = {
      'id': userId,
      "name": name,
      "email": email,
      "ccode": ccode,
      "phone": mobilenumber,
      "password": password,
      "referral_code": referral_code,
      "device_id": deviceId,
      "fcm_token": fcmToken,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.signup,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('+ + + + + + + + + + + $body');
    print('- - - - - - - - - - - ${response.rawBody}');
    print('Url - - - - - ${Config.baseurl + Config.signup}');

    if (!response.success || response.data == null) {
      isLoading.value = false;
      snackbar(context: context, text: "Something went wrong. Please try again.");
      return;
    }

    var data = response.data;

    if (data["Result"] == true) {
      signupModel = signupModelFromJson(response.rawBody ?? '');
      print("++++first iff++++");
      print("++++secound iff++++");
      permission = await Geolocator.checkPermission();
      SharedPreferences preferences = await SharedPreferences.getInstance();
      preferences.setString("userLogin", jsonEncode(data["customer_data"]));
      preferences.remove('pending_details_phone');
      loginSharedPreferencesSet(false);

      // Store JWT tokens
      if (data["access_token"] != null && data["refresh_token"] != null) {
        await TokenManager.saveTokens(
          accessToken: data["access_token"],
          refreshToken: data["refresh_token"],
        );
      }

      onesignalkey = data["general"]["one_app_id"];
      print("==========:----- (${onesignalkey})");
      print("=====Config.oneSignel=====:----- (${Config.oneSignel})");

      // initPlatformState(context: context);
      // var sendTags = {'subscription_user_Type': 'customer', 'Login_ID': data["customer_data"]["id"].toString()};
      // OneSignal.User.addTags(sendTags);

      // Get.offAll(Permission_screen());

      if (permission == LocationPermission.denied) {
        Get.offAll(const Permission_screen());
      } else {
        Get.offAll(BottomNavBarScreen(
        ));
      }

      snackbar(context: context, text: "${data["message"]}");
    } else {
      snackbar(context: context, text: "${data["message"]}");
    }
    isLoading.value = false;
  }
}
