import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends GetxController {
  Rx<Locale> locale = const Locale('en', 'English').obs;

  @override
  void onInit() {
    super.onInit();
    loadLocale();
  }

  Future<void> loadLocale() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? savedLocale = prefs.getString('app_locale');
    if (savedLocale != null) {
      List<String> localeParts = savedLocale.split('_');
      locale.value = Locale(localeParts[0], localeParts[1]);
      Get.updateLocale(locale.value);
    }
  }

  Future<void> changeLocale(Locale newLocale) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', '${newLocale.languageCode}_${newLocale.countryCode}');
    locale.value = newLocale;
    Get.updateLocale(newLocale);
  }
}
