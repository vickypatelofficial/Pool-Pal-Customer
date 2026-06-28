import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code_goods/auth_local_storage.dart';
import 'package:poolpal/api_code_goods/notification_service.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/utills/token_manager.dart';
import '../api_model/login_api_model.dart';
import '../app_screen/map_screen.dart';
import '../app_screen/permisiion_screen.dart';
import '../common_code/common_button.dart';

String onesignalkey = "";

void loginSharedPreferencesSet(bool value) async {
  SharedPreferences preferences = await SharedPreferences.getInstance();
  preferences.setBool("UserLogin", value);
}

class LoginController extends GetxController implements GetxService {
  LoginModel? loginModel;
  LocationPermission? permission;

  Future loginApi(
      {required context,
      required String phone,
      required String password,
      required String ccode}) async {
    final deviceId = await AuthLocalStorage.getDeviceId();
    final fcmToken = await AuthLocalStorage.getFirebaseFcmToken();
    Map body = {
      "phone": phone,
      "password": password,
      "ccode": ccode,
      "device_id": deviceId,
      "fcm_token": fcmToken,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.login,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('+ + + + + + + + + + +$body');
    print('- - - - - - - - - - -${response.rawBody}');

    if (!response.success || response.data == null) {
      snackbar(context: context, text: "Something went Wrong....!!!");
      return;
    }

    var data = response.data;

    if (data["Result"] == true) {
      loginModel = loginModelFromJson(response.rawBody ?? '');
      if (loginModel!.result == true) {
        permission = await Geolocator.checkPermission();
        print("{{{{{data}}}}} :--  ${jsonEncode(data["customer_data"])}");

        SharedPreferences preferences = await SharedPreferences.getInstance();
        preferences.setString("userLogin", jsonEncode(data["customer_data"]));
        preferences.remove('pending_details_phone'); // clear any stale incomplete-signup flag
        loginSharedPreferencesSet(false);

        // Store JWT tokens
        if (data["access_token"] != null && data["refresh_token"] != null) {
          await TokenManager.saveTokens(
            accessToken: data["access_token"],
            refreshToken: data["refresh_token"],
          );
        }

        // Initialize FCM notifications and send token to server
        await NotificationService().initNotifications();

        onesignalkey = data["general"]["one_app_id"];
        print("==========:----- (${onesignalkey})");
        print("=====Config.oneSignel=====:----- (${Config.oneSignel})");

        // initPlatformState(context: context);
        // var sendTags = {'subscription_user_Type': 'customer', 'Login_ID': data["customer_data"]["id"].toString()};
        // OneSignal.User.addTags(sendTags);

        if (permission == LocationPermission.denied) {
          Get.offAll(const Permission_screen());
        } else {
          Get.offAll(BottomNavBarScreen(
          ));
        }
        snackbar(context: context, text: "${data["message"]}");
        return data;
      } else {
        snackbar(context: context, text: "${data["message"]}");
      }
    } else {
      snackbar(context: context, text: "${data["message"]}");
    }
  }
}
