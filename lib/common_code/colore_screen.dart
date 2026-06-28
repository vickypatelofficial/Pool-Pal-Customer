import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 

import '../app_screen/map_screen.dart';

// Color theamcolore = const Color(0xFF193599);
Color theamcolor = const Color(0xffE7C334);
Color primaryColor = const Color(0xffE7C334);
/// Background color for all toast and snackbar messages
Color toastSnackbarBackgroundColor = const Color(0xFFE7C334);
/// Text color for all toast and snackbar messages
Color toastSnackbarTextColor = Colors.black;
// Color theamcolore = const Color(0xff4038FF);
Color greaycolore = const Color(0xffF6F6F6);
Color textColor2 = const Color(0xff1F2937);
Color textGraycolore = const Color(0xff6B7280);

class ColorNotifier with ChangeNotifier {
  // get background => isDark ? const Color(0xff161616) : Colors.white;
  get background => isDark ? const Color(0xffF5F5F5) : Color(0xffFFFFFF);
  get textColor => isDark ? Colors.white : Color(0xff111827);
  get containercolore => isDark ? const Color(0xff1C1C1C) : Colors.white;
  get containergreaycolore =>
      isDark ? const Color(0xff1C1C1C) : const Color(0xffF6F6F6);
  get languagecontainercolore =>
      isDark ? const Color(0xff232323) : const Color(0xFFF9F9F9);
  get driverlistcolore =>
      isDark ? const Color(0xff232323) : const Color(0xffF6F6F6);

  bool _isDark = false;
  bool get isDark => _isDark;

  void isAvailable(bool value) {
    _isDark = value;
    darkMode = value;
    notifyListeners();
  }
}
