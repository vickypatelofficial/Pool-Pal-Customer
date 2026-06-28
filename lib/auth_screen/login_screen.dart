import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:phone_number_hint/phone_number_hint.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/utills/app_fonts.dart';

import '../api_code/google_auth_controller.dart';
import '../api_code/login_controller.dart';
import '../api_code/mobile_check_controller.dart';
import '../api_code/msg91_api_controller.dart';
import '../api_code/sms_type_controller.dart';
import '../api_code/twilyo_api_controoler.dart';
import '../auth_screen/otp_verification_screen.dart';
import '../common_code/colore_screen.dart';
import '../common_code/common_button.dart' show showAppToast;
import 'package:sms_autodetect/sms_autodetect.dart' hide PinTheme;

TextEditingController signupmobilecontroller = TextEditingController();
String ccode = "+91";

class _StripCountryCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    String text = newValue.text;
    if (text.startsWith('+91')) {
      text = text.substring(3);
    } else if (text.startsWith('91') && text.length > 10) {
      text = text.substring(2);
    }
    return newValue.copyWith(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class PoolpalLoginPage extends StatefulWidget {
  const PoolpalLoginPage({super.key});

  @override
  State<PoolpalLoginPage> createState() => _PoolpalLoginPageState();
}

class _PoolpalLoginPageState extends State<PoolpalLoginPage> {
  SmstypeApiController smstypeApiController = Get.put(SmstypeApiController());
  MobilCheckController mobilCheckController = Get.put(MobilCheckController());
  MasgapiController masgapiController = Get.put(MasgapiController());
  TwilioapiController twilioapiController = Get.put(TwilioapiController());
  LoginController loginController = Get.put(LoginController());
  GoogleAuthController googleAuthController = Get.put(GoogleAuthController());

  final PhoneNumberHint _phoneNumberHint = PhoneNumberHint();
  bool _isMobileValid = false;
  bool _termsAccepted = false;

  @override
  void initState() {
    super.initState();
    smstypeApiController.smsApi(context);
    signupmobilecontroller.addListener(_onMobileChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestPhoneHint());
  }

  Future<void> _requestPhoneHint() async {
    String? rawPhone;
    try {
      rawPhone = await _phoneNumberHint.requestHint();
    } catch (_) {
      return;
    }
    if (rawPhone == null) return;

    String nationalNumber = rawPhone;
    if (rawPhone.startsWith('+91')) {
      nationalNumber = rawPhone.substring(3);
    } else if (rawPhone.startsWith('+')) {
      nationalNumber = rawPhone.replaceFirst(RegExp(r'^\+\d{1,3}'), '');
    }

    if (mounted) {
      setState(() {
        signupmobilecontroller.text = nationalNumber;
        _isMobileValid = _validateMobileNumber(nationalNumber);
      });
    }
  }

  void _onMobileChanged() {
    setState(() {
      _isMobileValid = _validateMobileNumber(signupmobilecontroller.text.trim());
    });
  }

  @override
  void dispose() {
    signupmobilecontroller.removeListener(_onMobileChanged);
    super.dispose();
  }

  bool _validateMobileNumber(String mobile) {
    if (mobile.length != 10) return false;
    final firstDigit = mobile[0];
    return firstDigit == '6' ||
        firstDigit == '7' ||
        firstDigit == '8' ||
        firstDigit == '9';
  }

  void _onSendCode() async {
    HapticFeedback.mediumImpact();
    if (!_isMobileValid) {
      showAppToast('Please enter a valid mobile number'.tr);
      return;
    }
    if (!_termsAccepted) {
      showAppToast('Please accept Terms & Conditions'.tr);
      return;
    }

    // Fetch app signature for SMS auto-read on Android
    String appSignature = '';
    try {
      appSignature = await SmsAutoDetect().getAppSignature;
    } catch (_) {}

    await masgapiController.msgApi(
      mobilenumber: signupmobilecontroller.text.trim(),
      appSignature: appSignature,
    );

    if (!mounted) return;
    // Only navigate if OTP was successfully sent
    if (masgapiController.msgApiModel == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          verificationId: masgapiController.msgApiModel?.otp ?? "",
          phoneNumber: signupmobilecontroller.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),

                // Logo
                Center(
                  child: Image.asset(
                    'assets/images/poolpal_no_bg.png',
                    height: 180,
                    width: 180,
                    fit: BoxFit.contain,
                  ),
                ),

                const SizedBox(height: 40),

                // Heading
                Text(
                  'Login Account'.tr,
                  style: TextStyle(
                    color: const Color(0xFF1A1A1A),
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    fontFamily: AppFonts.fontFamily,
                    letterSpacing: -0.6,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'You will receive a 6-digit code\nto verify your number'.tr,
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                    height: 1.4,
                    letterSpacing: -0.3,
                    fontFamily: AppFonts.fontFamily,
                  ),
                ),

                const SizedBox(height: 24),

                // Phone field
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 16),
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(
                                color: Colors.grey.shade200, width: 1.5),
                          ),
                        ),
                        child: Text(
                          '+91',
                          style: TextStyle(
                            color: const Color(0xFF1A1A1A),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            fontFamily: AppFonts.fontFamily,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: signupmobilecontroller,
                          keyboardType: TextInputType.phone,
                          autofillHints: const [
                            AutofillHints.telephoneNumberNational
                          ],
                          inputFormatters: [
                            _StripCountryCodeFormatter(),
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            fontFamily: AppFonts.fontFamily,
                            color: const Color(0xFF1A1A1A),
                            letterSpacing: -0.2,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter your mobile number'.tr,
                            hintStyle: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 14,
                              fontFamily: AppFonts.fontFamily,
                              letterSpacing: -0.2,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Terms & Conditions
                InkWell(
                  onTap: () {
                    setState(() {
                      _termsAccepted = !_termsAccepted;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 22,
                          width: 22,
                          child: Checkbox(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            value: _termsAccepted,
                            onChanged: (value) {
                              setState(() {
                                _termsAccepted = value ?? false;
                              });
                            },
                            activeColor: primaryColor,
                            checkColor: Colors.black87,
                            side: BorderSide(
                              color: _termsAccepted
                                  ? primaryColor
                                  : Colors.grey.shade400,
                              width: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: RichText(
                              text: TextSpan(
                                text: 'I agree to the PoolPal '.tr,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontFamily: AppFonts.fontFamily,
                                  letterSpacing: -0.2,
                                  height: 1.4,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Terms & Conditions'.tr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.blue.shade700,
                                      decoration: TextDecoration.underline,
                                      fontFamily: AppFonts.fontFamily,
                                      letterSpacing: -0.2,
                                      height: 1.4,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        _openWebLink('https://poolpal.in/');
                                      },
                                  ),
                                  TextSpan(
                                    text: ' and '.tr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Privacy Policy'.tr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.blue.shade700,
                                      decoration: TextDecoration.underline,
                                      fontFamily: AppFonts.fontFamily,
                                      letterSpacing: -0.2,
                                      height: 1.4,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        _openWebLink('https://poolpal.in/');
                                      },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Send Code button
                Obx(() => SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: masgapiController.isLoading.value
                            ? null
                            : (_isMobileValid && _termsAccepted)
                                ? _onSendCode
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.black87,
                          disabledBackgroundColor:
                              primaryColor.withValues(alpha: 0.4),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: masgapiController.isLoading.value
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.black54,
                                ),
                              )
                            : Text(
                                'Send Code'.tr,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: AppFonts.fontFamily,
                                  letterSpacing: -0.3,
                                  color: const Color(0xFF1A1A1A),
                                ),
                              ),
                      ),
                    )),

                // Google Sign-In (Android only)
                if (Platform.isAndroid) ...[
                  const SizedBox(height: 16),

                  // Divider with "or"
                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'or'.tr,
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 13,
                            fontFamily: AppFonts.fontFamily,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Google Sign-In button
                  Obx(() => SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton(
                          onPressed: googleAuthController.isLoading.value
                              ? null
                              : () => googleAuthController.signInWithGoogle(context),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            backgroundColor: Colors.white,
                            elevation: 0,
                          ),
                          child: googleAuthController.isLoading.value
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.black54,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/images/google_logo.png',
                                      height: 22,
                                      width: 22,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Continue with Google'.tr,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        fontFamily: AppFonts.fontFamily,
                                        letterSpacing: -0.3,
                                        color: const Color(0xFF1A1A1A),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      )),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }



  Future<void> _openWebLink(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}
