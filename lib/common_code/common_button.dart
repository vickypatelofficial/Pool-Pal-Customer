// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app_style.dart';
import 'colore_screen.dart';

Widget CommonButton(
    {String? txt1,
    String? txt2,
    required Color containcolore,
    context,
    required void Function() onPressed1,
    Color? textColor}) {
  final effectiveTextColor = textColor ?? AppButtonStyles.primaryTextColor;
  final textStyle = TextStyle(
    fontFamily: AppFonts.fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: effectiveTextColor,
    height: 1.02,
    letterSpacing: -0.55,
  );
  return Container(
      height: AppButtonStyles.buttonHeight,
      decoration: BoxDecoration(
        color: containcolore,
        borderRadius: BorderRadius.circular(AppButtonStyles.borderRadius),
      ),
      child: ElevatedButton(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: MaterialStatePropertyAll(containcolore),
          shape: MaterialStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(
                  AppButtonStyles.borderRadius,
                ),
              ),
            ),
          ),
        ),
        onPressed: onPressed1,
        child: Center(
          child: Text(
            [txt1, txt2]
                .where((t) => t != null && t.toString().isNotEmpty)
                .join(' '),
            textAlign: TextAlign.center,
            style: textStyle,
          ),
        ),
      ));
}

Widget CommonOutLineButton(
    {String? txt1,
    String? txt2,
    required Color bordercolore,
    context,
    required void Function() onPressed1,
    Color? clore}) {
  final effectiveColor = clore ?? AppButtonStyles.primaryTextColor;
  final textStyle = TextStyle(
    fontFamily: AppFonts.fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: effectiveColor,
    height: 1.02,
    letterSpacing: -0.55,
  );
  return Container(
      height: AppButtonStyles.buttonHeight,
      width: MediaQuery.of(context).size.width,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppButtonStyles.borderRadius),
          color: theamcolor.withAlpha(40)),
      child: OutlinedButton(
        style: ButtonStyle(
            shape: MaterialStatePropertyAll(RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                    Radius.circular(AppButtonStyles.borderRadius)))),
            side: MaterialStatePropertyAll(
                BorderSide(color: bordercolore, width: 1.5))),
        onPressed: onPressed1,
        child: Center(
          child: Text(
            [txt1, txt2]
                .where((t) => t != null && t.toString().isNotEmpty)
                .join(' '),
            textAlign: TextAlign.center,
            style: textStyle,
          ),
        ),
      ));
}

ColorNotifier notifier = ColorNotifier();
Widget CommonTextfiled200(
    {required String txt,
    TextEditingController? controller,
    required BuildContext context}) {
  notifier = Provider.of<ColorNotifier>(context, listen: true);
  return TextFormField(
    controller: controller,
    style:
        TextStyle(fontFamily: AppFonts.fontFamily, color: notifier.textColor),
    validator: (value) {
      if (value == null || value.isEmpty) {
        return 'Please enter some text';
      }
      return null;
    },
    decoration: InputDecoration(
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 15),
      border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: Colors.red)),
      enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: Colors.grey.withOpacity(0.4))),
      hintText: txt,
      hintStyle: TextStyle(
          fontFamily: AppFonts.fontFamily, color: Colors.grey, fontSize: 14),
      focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: theamcolor)),
    ),
  );
}

Widget CommonTextfiled400(
    {required TextInputType? keyboardType,
    required String txt,
    TextEditingController? controller,
    double? borderRadius,
    required BuildContext context,
    required String? Function(String?) validator,
    List<TextInputFormatter>? inputFormatters,
    Function(String)? onChanged,
    Widget? prefixWidget,
    Widget? suffixWidget
    // ✅ new optional param
    }) {
  final notifier = Provider.of<ColorNotifier>(context, listen: true);

  return TextFormField(
      controller: controller,
      style:
          TextStyle(fontFamily: AppFonts.fontFamily, color: notifier.textColor),
      validator: validator,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      decoration: InputDecoration(
        prefixIcon: prefixWidget,
        suffixIcon: suffixWidget,
        contentPadding:
            const EdgeInsets.symmetric(vertical: 15, horizontal: 15),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(borderRadius ?? 10)),
            borderSide: BorderSide(color: Colors.red)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(borderRadius ?? 20)),
            borderSide: BorderSide(color: Color(0xffE5E7EB))),
        hintText: txt,
        hintStyle: TextStyle(
            fontFamily: AppFonts.fontFamily, color: Colors.grey, fontSize: 14),
        focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            borderSide: BorderSide(color: theamcolor)),
      ));
}

Widget CommonTextfiled2(
    {required String txt,
    TextEditingController? controller,
    required BuildContext context}) {
  return TextField(
    controller: controller,
    style: TextStyle(fontFamily: AppFonts.fontFamily, color: Colors.black),
    decoration: InputDecoration(
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 15),
      border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: Colors.red)),
      enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: Colors.grey.withOpacity(0.4))),
      hintText: txt,
      hintStyle: TextStyle(
          fontFamily: AppFonts.fontFamily, color: Colors.grey, fontSize: 14),
      focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: theamcolor)),
    ),
  );
}

void showAppToast(String msg, {int timeInSecForIosWeb = 2}) {
  if (msg.toLowerCase().contains('customer not found')) return;

  Fluttertoast.showToast(
    msg: msg,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
    timeInSecForIosWeb: timeInSecForIosWeb,
  );
}

ScaffoldFeatureController<SnackBar, SnackBarClosedReason> snackBar(
    {required context, required String text}) {
  return ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                letterSpacing: -0.2,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: const Color(0xFF1A1A1A),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

ScaffoldFeatureController<SnackBar, SnackBarClosedReason> snackbar(
    {required context, required String text}) {
  return ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text, style: TextStyle(color: toastSnackbarTextColor)),
      backgroundColor: toastSnackbarBackgroundColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 4,
    ),
  );
}
