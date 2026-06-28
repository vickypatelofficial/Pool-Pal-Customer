// app_styles.dart
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/common_code/colore_screen.dart';

/// Centralized button styling for consistent look across the app
class AppButtonStyles {
  static const double buttonHeight = 54;
  static const double borderRadius = 12;
  static const double iconSize = 20;

  static TextStyle primaryTextStyle = const TextStyle(
    fontFamily: AppFonts.fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Color(0xff1F2937),
    height: 1.02,
    letterSpacing: -0.55,
  );

  static TextStyle outlineTextStyle = const TextStyle(
    fontFamily: AppFonts.fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Color(0xff1F2937),
    height: 1.02,
    letterSpacing: -0.55,
  );

  static Color get primaryColor => theamcolor;
  static Color get primaryTextColor => const Color(0xff1F2937);
}

class AppStyles {
  static TextStyle appBarTitleStyle = const TextStyle(
    fontFamily: AppFonts.fontFamily,
    color: Colors.black,
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.02,
    letterSpacing: -0.55,
  );

  static TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 32,
      fontWeight: FontWeight.bold,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    displayMedium: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w600,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    displaySmall: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w600,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    headlineMedium: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 20,
      fontWeight: FontWeight.bold,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    headlineSmall: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w500,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    titleLarge: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w500,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    bodyLarge: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.normal,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    bodyMedium: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.normal,
      height: 1.02,
      letterSpacing: -0.55,
    ),
    bodySmall: TextStyle(
      fontFamily: AppFonts.fontFamily,
      fontSize: 11,
      color: Colors.grey,
      height: 1.02,
      letterSpacing: -0.55,
    ),
  );
}
