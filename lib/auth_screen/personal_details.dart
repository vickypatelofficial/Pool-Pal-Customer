import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:phone_number_hint/phone_number_hint.dart';
import 'package:sms_autodetect/sms_autodetect.dart' hide PinTheme;
import 'package:pinput/pinput.dart';
import 'package:poolpal/api_code/google_auth_controller.dart';
import 'package:poolpal/api_code/login_controller.dart';
import 'package:poolpal/api_code/signup_controller.dart';
import 'package:poolpal/auth_screen/login_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PersonalDetailsScreen extends StatefulWidget {
  const PersonalDetailsScreen({
    super.key,
    required this.phone,
    this.googleEmail,
    this.googleName,
    this.isGoogleLogin = false,
  });

  final String phone;
  final String? googleEmail;
  final String? googleName;
  final bool isGoogleLogin;

  @override
  State<PersonalDetailsScreen> createState() => _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends State<PersonalDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _referController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  final SignupController _signupController = Get.put(SignupController());
  final PhoneNumberHint _phoneNumberHint = PhoneNumberHint();

  bool _isFormValid = false;
  bool _isPhoneVerified = false;
  bool _showOtpField = false;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;

  // OTP timer
  Timer? _otpTimer;
  int _secondsRemaining = 0;
  String _appSignature = '';

  @override
  void initState() {
    super.initState();

    // Pre-fill Google data
    if (widget.isGoogleLogin) {
      _emailController.text = widget.googleEmail ?? '';
      _nameController.text = widget.googleName ?? '';
      // For Google login, phone is empty — user must enter and verify
      if (widget.phone.isNotEmpty) {
        _phoneController.text = widget.phone;
        _isPhoneVerified = true;
      } else {
        // Auto-request phone hint on Android
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _requestPhoneHint());
      }
    } else {
      // Normal OTP login flow — phone already verified
      _phoneController.text = widget.phone;
      _isPhoneVerified = true;
    }

    _nameController.addListener(_onFieldChanged);
    _emailController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);
    _signupController.isLoading.listen((_) {
      if (mounted) setState(() {});
    });
    _savePendingPhone(widget.phone);
    _fetchAppSignature();
  }

  Future<void> _fetchAppSignature() async {
    try {
      _appSignature = await SmsAutoDetect().getAppSignature;
    } catch (_) {}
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
        _phoneController.text = nationalNumber;
      });
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFieldChanged);
    _emailController.removeListener(_onFieldChanged);
    _phoneController.removeListener(_onFieldChanged);
    _nameController.dispose();
    _emailController.dispose();
    _referController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _otpTimer?.cancel();
    super.dispose();
  }

  void _onFieldChanged() {
    final nameOk = _nameController.text.trim().isNotEmpty;
    final emailText = _emailController.text.trim();
    final emailOk = emailText.isEmpty || _isValidEmail(emailText);
    final phoneOk = widget.isGoogleLogin
        ? _isPhoneVerified
        : widget.phone.isNotEmpty;
    setState(() {
      _isFormValid = nameOk && emailOk && phoneOk;
    });
  }

  bool _isValidEmail(String value) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(value);
  }

  bool _validateMobileNumber(String mobile) {
    if (mobile.length != 10) return false;
    final firstDigit = mobile[0];
    return firstDigit == '6' ||
        firstDigit == '7' ||
        firstDigit == '8' ||
        firstDigit == '9';
  }

  static Future<void> _savePendingPhone(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pending_details_phone', phone);
  }

  // Send OTP for phone verification (Google login flow)
  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (!_validateMobileNumber(phone)) {
      showAppToast('Please enter a valid 10-digit mobile number'.tr);
      return;
    }

    setState(() => _isSendingOtp = true);
    try {
      final body = <String, dynamic>{"phoneno": phone};
      if (_appSignature.isNotEmpty) {
        body["app_signature"] = _appSignature;
      }

      final response = await ApiHandler.post(
        Config.baseurl + Config.msgapi,
        context: context,
        body: body,
        showErrorSnackbar: false,
      );

      if (response.success) {
        setState(() {
          _showOtpField = true;
          _secondsRemaining = 30;
        });
        _startOtpTimer();
        showAppToast('OTP sent successfully'.tr);
        _listenForSms();
      } else {
        showAppToast('Failed to send OTP. Please try again.'.tr);
      }
    } catch (e) {
      showAppToast('Failed to send OTP'.tr);
    } finally {
      setState(() => _isSendingOtp = false);
    }
  }

  void _startOtpTimer() {
    _otpTimer?.cancel();
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  StreamSubscription? _smsSub;

  void _listenForSms() async {
    try {
      final sms = SmsAutoDetect();
      _smsSub?.cancel();
      _smsSub = sms.code.listen((data) {
        final code = data['code'] ?? '';
        if (code.length >= 4 && mounted) {
          setState(() {
            _otpController.text = code;
          });
        }
      });
      await sms.listenForCode();
    } catch (_) {}
  }

  // Verify OTP
  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      showAppToast('Please enter the 6-digit OTP'.tr);
      return;
    }

    setState(() => _isVerifyingOtp = true);
    try {
      final response = await ApiHandler.post(
        "${Config.baseurl}otp_verify",
        context: context,
        headers: {"Accept": "application/json"},
        body: {
          "phoneno": _phoneController.text.trim(),
          "otp": otp,
        },
        showErrorSnackbar: false,
      );

      if (response.success && response.data != null) {
        setState(() {
          _isPhoneVerified = true;
          _showOtpField = false;
        });
        _otpTimer?.cancel();
        _smsSub?.cancel();
        _onFieldChanged(); // re-check form validity
        showAppToast('Phone number verified!'.tr);
      } else {
        showAppToast('Invalid OTP. Please try again.'.tr);
      }
    } catch (e) {
      showAppToast('Verification failed'.tr);
    } finally {
      setState(() => _isVerifyingOtp = false);
    }
  }

  void _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (widget.isGoogleLogin && !_isPhoneVerified) {
      showAppToast('Please verify your phone number first'.tr);
      return;
    }
    HapticFeedback.mediumImpact();

    final phone =
        widget.isGoogleLogin ? _phoneController.text.trim() : widget.phone;

    await _signupController.signupApi(
      context: context,
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      ccode: ccode,
      mobilenumber: phone,
      password: "123456",
      referral_code: _referController.text.trim(),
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // Logo
                  Center(
                    child: Image.asset(
                      'assets/images/poolpal_no_bg.png',
                      height: 140,
                      width: 140,
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Heading
                  Text(
                    'Your Details'.tr,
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
                    'Tell us a bit about yourself to get started'.tr,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 14,
                      height: 1.4,
                      letterSpacing: -0.3,
                      fontFamily: AppFonts.fontFamily,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Full Name
                  _buildLabel('Full Name'),
                  const SizedBox(height: 8),
                  _buildField(
                    controller: _nameController,
                    hint: 'Enter your full name'.tr,
                    keyboardType: TextInputType.name,
                    autofillHints: const [AutofillHints.name],
                    textCapitalization: TextCapitalization.words,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Name is required'.tr
                        : null,
                  ),

                  const SizedBox(height: 16),

                  // Email
                  Row(
                    children: [
                      _buildLabel('Email Address'.tr),
                      const SizedBox(width: 6),
                      Text(
                        '(optional)'.tr,
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                          fontFamily: AppFonts.fontFamily,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (widget.isGoogleLogin)
                    _buildReadonlyField(
                      value: _emailController.text,
                      prefixIcon: Icons.mail_outline_rounded,
                      suffixIcon: Icons.verified_rounded,
                      suffixColor: Colors.green.shade400,
                    )
                  else
                    _buildField(
                      controller: _emailController,
                      hint: 'Enter your email address'.tr,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      prefixIcon: Icons.mail_outline_rounded,
                      validator: (v) {
                        if (v != null && v.trim().isNotEmpty && !_isValidEmail(v.trim()))
                          return 'Enter a valid email'.tr;
                        return null;
                      },
                    ),

                  const SizedBox(height: 16),

                  // Phone
                  _buildLabel('Mobile Number'.tr),
                  const SizedBox(height: 8),
                  if (widget.isGoogleLogin && !_isPhoneVerified)
                    _buildGooglePhoneSection()
                  else
                    _buildVerifiedPhoneField(),

                  // OTP Field (Google login flow)
                  if (_showOtpField && widget.isGoogleLogin) ...[
                    const SizedBox(height: 16),
                    _buildOtpSection(),
                  ],

                  const SizedBox(height: 16),

                  // Referral (optional)
                  Row(
                    children: [
                      _buildLabel('Referral Code'.tr),
                      const SizedBox(width: 6),
                      Text(
                        '(optional)'.tr,
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                          fontFamily: AppFonts.fontFamily,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildField(
                    controller: _referController,
                    hint: 'Enter referral code'.tr,
                    keyboardType: TextInputType.text,
                    textCapitalization: TextCapitalization.characters,
                    prefixIcon: Icons.card_giftcard_rounded,
                  ),

                  const SizedBox(height: 32),

                  // Submit button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _signupController.isLoading.value
                          ? null
                          : _isFormValid
                              ? _submit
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
                      child: _signupController.isLoading.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.black54,
                              ),
                            )
                          : Text(
                              'Continue'.tr,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                fontFamily: AppFonts.fontFamily,
                                letterSpacing: -0.3,
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Logout button
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _showLogoutConfirmation(context),
                      icon: Icon(Icons.logout_rounded,
                          size: 18, color: Colors.red.shade400),
                      label: Text(
                        'Logout'.tr,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppFonts.fontFamily,
                          color: Colors.red.shade400,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.logout_rounded,
                  color: Colors.red.shade400, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              'Sign Out'.tr,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                fontFamily: AppFonts.fontFamily,
                color: const Color(0xFF1A1A1A),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Are you sure you want to sign out\nof your account?'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
                fontFamily: AppFonts.fontFamily,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: Colors.grey.shade300, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Cancel'.tr,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppFonts.fontFamily,
                          color: const Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        try {
                          final googleAuth =
                              Get.find<GoogleAuthController>();
                          await googleAuth.signOut();
                        } catch (_) {}
                        loginSharedPreferencesSet(true);
                        Get.offAll(const PoolpalLoginPage());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade400,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Sign Out'.tr,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamily: AppFonts.fontFamily,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Helper Widgets ────────────────────────────────────────────────

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF1A1A1A),
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFamily: AppFonts.fontFamily,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required TextInputType keyboardType,
    required IconData prefixIcon,
    List<String>? autofillHints,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        autofillHints: autofillHints,
        textCapitalization: textCapitalization,
        validator: validator,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          fontFamily: AppFonts.fontFamily,
          color: const Color(0xFF1A1A1A),
          letterSpacing: -0.2,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey.shade400,
            fontSize: 14,
            fontFamily: AppFonts.fontFamily,
            letterSpacing: -0.2,
          ),
          prefixIcon: Icon(prefixIcon, color: Colors.grey.shade500, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          errorStyle: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  /// Readonly field for Google-provided email
  Widget _buildReadonlyField({
    required String value,
    required IconData prefixIcon,
    IconData? suffixIcon,
    Color? suffixColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Icon(prefixIcon, color: Colors.grey.shade400, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                fontFamily: AppFonts.fontFamily,
                color: Colors.grey.shade500,
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (suffixIcon != null)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Icon(suffixIcon,
                  color: suffixColor ?? Colors.green.shade400, size: 20),
            ),
          const SizedBox(height: 52),
        ],
      ),
    );
  }

  /// Verified phone field (normal OTP login, or after Google login phone verified)
  Widget _buildVerifiedPhoneField() {
    final phone =
        widget.isGoogleLogin ? _phoneController.text : widget.phone;
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Icon(Icons.phone_outlined,
                color: Colors.grey.shade400, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              phone,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                fontFamily: AppFonts.fontFamily,
                color: Colors.grey.shade500,
                letterSpacing: -0.2,
              ),
            ),
          ),
          Icon(Icons.verified_rounded,
              color: Colors.green.shade400, size: 20),
          // Show "Change" button only for Google login flow
          if (widget.isGoogleLogin) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isPhoneVerified = false;
                  _showOtpField = false;
                  _otpController.clear();
                  _otpTimer?.cancel();
                  _secondsRemaining = 0;
                  _onFieldChanged();
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Change'.tr,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFamily: AppFonts.fontFamily,
                    color: const Color(0xFF1A1A1A),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: 14),
          const SizedBox(height: 52),
        ],
      ),
    );
  }

  /// Phone input + Send OTP button for Google login flow
  Widget _buildGooglePhoneSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                decoration: BoxDecoration(
                  border: Border(
                    right:
                        BorderSide(color: Colors.grey.shade200, width: 1.5),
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
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [
                    AutofillHints.telephoneNumberNational
                  ],
                  inputFormatters: [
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
                    hintText: 'Enter mobile number'.tr,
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

        const SizedBox(height: 12),

        // Send OTP button
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: _isSendingOtp ||
                    (_showOtpField && _secondsRemaining > 0)
                ? null
                : _sendOtp,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor.withValues(alpha: 0.85),
              foregroundColor: Colors.black87,
              disabledBackgroundColor:
                  primaryColor.withValues(alpha: 0.3),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSendingOtp
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black54,
                    ),
                  )
                : Text(
                    _showOtpField
                        ? (_secondsRemaining > 0
                            ? 'Resend in 0:${_secondsRemaining.toString().padLeft(2, '0')}'
                            : 'Resend OTP'.tr)
                        : 'Send OTP'.tr,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppFonts.fontFamily,
                      letterSpacing: -0.2,
                      color: const Color(0xFF1A1A1A),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  /// OTP input + Verify section
  Widget _buildOtpSection() {
    final defaultPinTheme = PinTheme(
      width: 46,
      height: 50,
      textStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        fontFamily: AppFonts.fontFamily,
        color: const Color(0xFF1A1A1A),
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Enter OTP'.tr),
        const SizedBox(height: 8),
        Center(
          child: Pinput(
            length: 6,
            controller: _otpController,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: focusedPinTheme,
            submittedPinTheme: filledPinTheme,
            cursor: Container(
              width: 2,
              height: 20,
              color: primaryColor,
            ),
            keyboardType: TextInputType.number,
            onCompleted: (_) => _verifyOtp(),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: _isVerifyingOtp ? null : _verifyOtp,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.black87,
              disabledBackgroundColor:
                  primaryColor.withValues(alpha: 0.4),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isVerifyingOtp
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black54,
                    ),
                  )
                : Text(
                    'Verify Phone'.tr,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppFonts.fontFamily,
                      letterSpacing: -0.2,
                      color: const Color(0xFF1A1A1A),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
