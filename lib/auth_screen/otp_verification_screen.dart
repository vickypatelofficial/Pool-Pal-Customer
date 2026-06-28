import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';
import 'package:sms_autodetect/sms_autodetect.dart' hide PinTheme;
import 'package:poolpal/utills/app_fonts.dart';

import 'package:poolpal/api_code/otp_verify_controller.dart';
import 'package:poolpal/common_code/colore_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String verificationId;
  final String phoneNumber;

  const OtpVerificationScreen({
    super.key,
    required this.verificationId,
    required this.phoneNumber,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final OtpVerifyController controller = Get.put(OtpVerifyController());
  final TextEditingController _pinController = TextEditingController();
  final _sms = SmsAutoDetect();
  StreamSubscription? _smsSub;
  String _appSignature = '';

  @override
  void initState() {
    super.initState();
    _startSmsListener();
  }

  void _startSmsListener() async {
    try {
      _appSignature = await _sms.getAppSignature;
    } catch (_) {}
    try {
      _smsSub?.cancel();
      _smsSub = _sms.code.listen((data) {
        final code = data['code'] ?? '';
        if (code.length >= 4 && mounted) {
          setState(() {
            _pinController.text = code;
            controller.otpController.text = code;
          });
        }
      });
      await _sms.listenForCode();
    } catch (_) {}
  }

  @override
  void dispose() {
    _smsSub?.cancel();
    _sms.unregisterListener();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _verifyOTP() async {
    final otp = _pinController.text.trim();
    if (otp.length != 6) return;
    controller.otpController.text = otp;
    await controller.verifyOtp(phone: widget.phoneNumber);
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 52,
      height: 56,
      textStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        fontFamily: AppFonts.fontFamily,
        color: const Color(0xFF1A1A1A),
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(color: primaryColor, width: 2),
      color: primaryColor.withValues(alpha: 0.06),
    );

    final filledPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(color: primaryColor, width: 1.5),
      color: primaryColor.withValues(alpha: 0.08),
    );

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

                // Back button
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Lock icon
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    size: 30,
                    color: primaryColor,
                  ),
                ),

                const SizedBox(height: 24),

                // Heading
                Text(
                  'Enter verification\ncode'.tr,
                  style: TextStyle(
                    color: const Color(0xFF1A1A1A),
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    fontFamily: AppFonts.fontFamily,
                    letterSpacing: -0.6,
                    height: 1.15,
                  ),
                ),

                const SizedBox(height: 10),

                // Subtitle
                RichText(
                  text: TextSpan(
                    text: 'We sent a 6-digit code to '.tr,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 14,
                      height: 1.4,
                      letterSpacing: -0.3,
                      fontFamily: AppFonts.fontFamily,
                    ),
                    children: [
                      TextSpan(
                        text: '+91 ${widget.phoneNumber}',
                        style: TextStyle(
                          color: const Color(0xFF1A1A1A),
                          fontWeight: FontWeight.w600,
                          fontFamily: AppFonts.fontFamily,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 36),

                // Pinput OTP field
                Center(
                  child: Pinput(
                    length: 6,
                    controller: _pinController,
                    defaultPinTheme: defaultPinTheme,
                    focusedPinTheme: focusedPinTheme,
                    submittedPinTheme: filledPinTheme,
                    cursor: Container(
                      width: 2,
                      height: 22,
                      color: primaryColor,
                    ),
                    keyboardType: TextInputType.number,
                    onCompleted: (_) => _verifyOTP(),
                  ),
                ),

                const SizedBox(height: 28),

                // Timer / Resend row
                Center(
                  child: Obx(() {
                    if (controller.isResendEnabled.value) {
                      return GestureDetector(
                        onTap: () {
                          _startSmsListener();
                          controller.resendOtp(phone: widget.phoneNumber, appSignature: _appSignature);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.refresh_rounded,
                                  size: 16, color: primaryColor),
                              const SizedBox(width: 6),
                              Text(
                                'Resend code'.tr,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF1A1A1A),
                                  fontFamily: AppFonts.fontFamily,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    } else {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 16, color: Colors.grey.shade500),
                          const SizedBox(width: 6),
                          Text(
                            'Resend code in 0:${controller.secondsRemaining.value.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade500,
                              fontFamily: AppFonts.fontFamily,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      );
                    }
                  }),
                ),

                const SizedBox(height: 36),

                // Verify button
                Obx(() => SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed:
                            controller.isLoading.value ? null : _verifyOTP,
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
                        child: controller.isLoading.value
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.black54,
                                ),
                              )
                            : Text(
                                'Verify'.tr,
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

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
