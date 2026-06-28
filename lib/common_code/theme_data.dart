// app_theme.dart
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:poolpal/common_code/app_style.dart';
import 'package:poolpal/common_code/colore_screen.dart';




class AppTheme {
  static Color appColor = theamcolor;
  // static Color appColor = Color(0xFF193599);


  static ThemeData lightTheme = ThemeData(
    fontFamily: 'SofiaRegular',
    useMaterial3: false,
    splashColor: Colors.transparent,
    hoverColor: Colors.transparent,
    highlightColor: Colors.transparent,
    dividerColor: Colors.transparent,
    textTheme: AppStyles.textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: AppStyles.appBarTitleStyle,
      iconTheme: const IconThemeData(
        color: Colors.black,
        size: 16,
      ),
      
    ),
  );
}
