// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:lottie/lottie.dart';
import 'package:otp_text_field/otp_field.dart';
import 'package:otp_text_field/otp_field_style.dart';
import 'package:otp_text_field/style.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:poolpal/auth_screen/onmobile1_screen.dart';
import 'package:poolpal/auth_screen/otp_verification_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'dart:ui' as ui;
import '../api_code/forgot_api_controller.dart';
import '../api_code/login_controller.dart';
import '../api_code/mobile_check_controller.dart';
import '../api_code/msg91_api_controller.dart';
import '../api_code/sms_type_controller.dart';
import '../api_code/twilyo_api_controoler.dart';
import '../common_code/common_button.dart';
import 'onmobile2_screen.dart';
import 'personal_details.dart';

TextEditingController signupmobilecontroller = TextEditingController();
String ccode = "";
String smscode = '';

class OnbordingScreen extends StatefulWidget {
  const OnbordingScreen({super.key});

  @override
  State<OnbordingScreen> createState() => _OnbordingScreenState();
}

class _OnbordingScreenState extends State<OnbordingScreen> {
  void initState() {
    super.initState();
    // camerapermission();

    smstypeApiController.smsApi(context);

    _currentPage = 0;

    _slides = [
      Slide("assets/lottie/1st.json", provider.discover, provider.healthy),
      Slide("assets/lottie/2nd.json", provider.order, provider.orderthe),
      Slide("assets/lottie/3rd.json", provider.lets, provider.cooking),
    ];

    _pageController = PageController(initialPage: _currentPage);

    super.initState();
  }

  int _currentPage = 0;

  List<Slide> _slides = [];

  PageController _pageController = PageController();

  List<Widget> _buildSlides() {
    return _slides.map(_buildSlide).toList();
  }

  Widget _buildSlide(Slide slide) {
    return ClipOval(
        child: Image(
      image: AssetImage("assets/images/poolpal_logo.png"),
      fit: BoxFit.cover,
      height: 250,
    ));
  }

  //! handling the on page changed
  void _handlingOnPageChanged(int page) {
    setState(() => _currentPage = page);
  }

  //! building page indicator
  Widget _buildPageIndicator() {
    Row row =
        const Row(mainAxisAlignment: MainAxisAlignment.center, children: []);
    for (int i = 0; i < _slides.length; i++) {
      row.children.add(_buildPageIndicatorItem(i));
      if (i != _slides.length - 1)
        row.children.add(SizedBox(
          width: 10,
        ));
    }
    return row;
  }

  Widget _buildPageIndicatorItem(int index) {
    return Container(
      width: index == _currentPage ? 30 : 8,
      height: index == _currentPage ? 6 : 8,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: index == _currentPage
              ? Colors.grey
              : Colors.grey.withOpacity(0.5)),
    );
  }

  sliderText() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Column(
        children: [
          const SizedBox(height: 20),
          SizedBox(
            width: Get.width,
            child: Text(
              _currentPage == 0
                  // ? "Empower Change, One Donation at a Time".tr
                  ? "Welcome to POOLPAL".tr
                  : _currentPage == 1
                      ? "Your Journey, Just a Tap Away".tr
                      : _currentPage == 2
                          ? "Wherever You Go, We’re Here".tr
                          : "",
              textAlign: TextAlign.center,
              style: GoogleFonts.roboto(
                fontSize: 22,
                color: notifier.textColor,
                fontWeight: FontWeight.w800,
              ), //heding Text
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: Get.width * 0.90,
            child: Text(
              _currentPage == 0
                  ? "Book everything in one app — from cabs and carpool rides to trucks and travel packages.Fast, reliable, and made for your journey."
                      .tr
                      .tr
                  : _currentPage == 1
                      ? "Experience fast, reliable, and safe rides with ease."
                          .tr
                          .tr
                      : _currentPage == 2
                          ? "Find a ride quickly and enjoy your journey hassle-free"
                              .tr
                              .tr
                          : "",
              textAlign: TextAlign.center,
              style: GoogleFonts.roboto(
                fontSize: 14,
                color: Colors.grey,
                height: 1.6,
              ), //subtext
            ),
          ),
        ],
      ),
    );
  }

  SmstypeApiController smstypeApiController = Get.put(SmstypeApiController());
  MobilCheckController mobilCheckController = Get.put(MobilCheckController());
  MasgapiController masgapiController = Get.put(MasgapiController());
  TwilioapiController twilioapiController = Get.put(TwilioapiController());
  LoginController loginController = Get.put(LoginController());
  ForgotController forgotController = Get.put(ForgotController());

  TextEditingController loginpassword = TextEditingController(text: "123456");
  TextEditingController forgotmobile = TextEditingController();
  TextEditingController newpasswordController = TextEditingController();
  TextEditingController conformpasswordController = TextEditingController();
  OtpFieldController otpController = OtpFieldController();

  String ccodeforgot = "";
  String? otpvarableforgot;

  bool login = false;
  LocationPermission? permission;

  bool islogincontroller = false;

  ColorNotifier notifier = ColorNotifier();

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              height: 16,
            ),
            ClipOval(
              child: Image(
                image: AssetImage("assets/images/poolpal_logo.png"),
                fit: BoxFit.cover,
                height: 241,
              ),
            ),
            SizedBox(
              height: 32,
            ),
            Container(
              width: Get.size.width,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3), // Shadow color
                    spreadRadius: 2,
                    blurRadius: 8,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // _buildPageIndicator(),
                  // const SizedBox(height: 150),
                  sliderText(),
                  SizedBox(
                    height: 20,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Login with Mobile number",
                        style: GoogleFonts.roboto(fontSize: 16),
                      ),
                      SizedBox(
                        height: 18,
                      ),
                      IntlPhoneField(
                        controller: signupmobilecontroller,
                        decoration: InputDecoration(
                          counterText: "",
                          enabledBorder: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: Colors.grey.withOpacity(0.4)),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          // labelText: 'Phone Number'.tr,
                          labelStyle: GoogleFonts.roboto(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                          border: OutlineInputBorder(
                            borderSide: const BorderSide(
                              color: Colors.grey,
                            ),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: theamcolor),
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        style: GoogleFonts.roboto(color: notifier.textColor),
                        flagsButtonPadding: EdgeInsets.zero,
                        showCountryFlag: false,
                        showDropdownIcon: false,
                        initialCountryCode: 'IN',
                        dropdownTextStyle: GoogleFonts.roboto(
                            color: notifier.textColor, fontSize: 15),
                        onCountryChanged: (value) {
                          setState(() {
                            // langth = value.maxLength;
                            // ccode = number.countryCode;
                          });
                        },
                        onChanged: (number) {
                          setState(() {
                            ccode = number.countryCode;
                          });
                        },
                      ),

                      const SizedBox(
                        height: 22,
                      ),
                      // GradientButton(
                      //   text: 'Continue',
                      //   onPressed: () {
                      //     // Get.to(() => OtpVerificationScreen());
                      //   },
                      //   height: 50,
                      // ),
                      CommonButton(
                          containcolore: theamcolor,
                          onPressed1: () {
                            // Navigator.push(context, MaterialPageRoute(builder: (context) => const Onmobile2Screen()));

                            if (signupmobilecontroller.text.isEmpty) {
                              // Fluttertoast.showToast(msg: "All fields are required.".tr);
                              snackbar(
                                  context: context,
                                  text: "All fields are required");
                            } else {
                              setState(() {
                                login = false;
                              });
                              mobilCheckController.MobileCheckApi(
                                      phone: signupmobilecontroller.text,
                                      ccode: ccode,
                                      context: context)
                                  .then(
                                (value) {
                                  print("//////////:---   ${value}");

                                  if (value['Result'] == true) {
                                    if (smstypeApiController
                                            .smaApiModel!.message ==
                                        "MSG91") {
                                      masgapiController
                                          .msgApi(
                                              mobilenumber: ccode +
                                                  signupmobilecontroller.text,
                                              context: context)
                                          .then(
                                        (value) {
                                          Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (context) =>
                                                      Onmobile2Screen(
                                                        otpvariable: int.parse(
                                                            "${masgapiController.msgApiModel!.otp}"),
                                                      )));
                                        },
                                      );
                                    } else if (smstypeApiController
                                            .smaApiModel!.message ==
                                        "Twilio") {
                                      print("******* Twilio *******");

                                      twilioapiController
                                          .twilioApi(
                                              mobilenumber: ccode +
                                                  signupmobilecontroller.text,
                                              context: context)
                                          .then(
                                        (value) {
                                          Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (context) =>
                                                      Onmobile2Screen(
                                                        otpvariable: int.parse(
                                                            "${twilioapiController.twilioApiModel!.otp}"),
                                                      )));
                                        },
                                      );
                                    } else if (smstypeApiController
                                            .smaApiModel!.message ==
                                        "No Auth") {
                                      // Navigator.push(
                                      //     context,
                                      //     MaterialPageRoute(
                                      //       builder: (context) =>
                                      //           const PersonalDetailsScreen(),
                                      //     ));
                                    } else {
                                      Fluttertoast.showToast(
                                          msg: "No Service".tr);
                                    }
                                  } else {
                                    setState(() {
                                      login = true;
                                    });

                                    if (signupmobilecontroller
                                            .text.isNotEmpty &&
                                        loginpassword.text.isNotEmpty) {
                                      islogincontroller = true;
                                      loginController
                                          .loginApi(
                                              context: context,
                                              phone:
                                                  signupmobilecontroller.text,
                                              password: loginpassword.text,
                                              ccode: ccode)
                                          .then(
                                        (value) {
                                          if (value["Result"] == true) {
                                            islogincontroller = false;
                                          } else {}
                                        },
                                      );
                                    } else {
                                      if (loginpassword.text.isEmpty) {
                                        // Fluttertoast.showToast(msg: "Enter Password".tr);
                                        snackbar(
                                            context: context,
                                            text: "Enter Password");
                                      } else {
                                        // Fluttertoast.showToast(msg: "All fields are required.".tr);
                                        snackbar(
                                            context: context,
                                            text: "All fields are required.");
                                      }
                                    }

                                    // print("not done condition");
                                    // Fluttertoast.showToast(msg: "${value['message']}".tr);
                                  }
                                },
                              );
                            }
                          },
                          context: context,
                          txt1: "Continue".tr),
                      SizedBox(
                        height: 12,
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              text: 'By clicking continue accept\n',
                              style: GoogleFonts.roboto(
                                fontSize: 14.0,
                                color: Colors.black,
                              ),
                              children: <TextSpan>[
                                TextSpan(
                                  text: 'terms and conditions',
                                  style: GoogleFonts.roboto(
                                    color: Colors.blue,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      // _launchUrl('https://example.com/terms');
                                      // print('Terms and Conditions tapped!');
                                    },
                                ),
                                TextSpan(
                                  text: ' & ',
                                  style: GoogleFonts.roboto(
                                    color: Colors.black, // Default text color
                                  ),
                                ),
                                TextSpan(
                                  text: 'Privacy Policy',
                                  style: GoogleFonts.roboto(
                                    color: Colors.blue,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      // _launchUrl('https://example.com/privacy');
                                      // print('Privacy Policy tapped!');
                                    },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Row(
                      //   children: [
                      //     const Spacer(),
                      //     InkWell(
                      //         onTap: () {
                      //           Get.bottomSheet(Container(
                      //             height: 220,
                      //             decoration: BoxDecoration(
                      //                 color: notifier.containercolore,
                      //                 borderRadius: const BorderRadius.only(
                      //                     topLeft: Radius.circular(10),
                      //                     topRight: Radius.circular(10))),
                      //             child: Padding(
                      //               padding: const EdgeInsets.only(
                      //                   left: 15, right: 15),
                      //               child: Column(
                      //                 mainAxisAlignment:
                      //                     MainAxisAlignment.start,
                      //                 crossAxisAlignment:
                      //                     CrossAxisAlignment.start,
                      //                 children: [
                      //                   const SizedBox(
                      //                     height: 20,
                      //                   ),
                      //                   Text("Forget Password ?".tr,
                      //                       style: GoogleFonts.roboto(
                      //                           color: notifier.textColor,
                      //                           fontSize: 16,
                      //                           fontWeight:
                      //                               FontWeight.bold)),
                      //                   const SizedBox(
                      //                     height: 10,
                      //                   ),
                      //                   IntlPhoneField(
                      //                     controller: forgotmobile,
                      //                     decoration: InputDecoration(
                      //                       counterText: "",
                      //                       enabledBorder:
                      //                           OutlineInputBorder(
                      //                         borderSide: BorderSide(
                      //                             color: Colors.grey
                      //                                 .withOpacity(0.4)),
                      //                         borderRadius:
                      //                             BorderRadius.circular(15),
                      //                       ),
                      //                       labelText: 'Phone Number'.tr,
                      //                       labelStyle: const GoogleFonts.roboto(
                      //                         color: Colors.grey,
                      //                         fontSize: 14,
                      //                       ),
                      //                       border: OutlineInputBorder(
                      //                         borderSide: const BorderSide(
                      //                           color: Colors.grey,
                      //                         ),
                      //                         borderRadius:
                      //                             BorderRadius.circular(15),
                      //                       ),
                      //                       focusedBorder:
                      //                           OutlineInputBorder(
                      //                         borderSide: BorderSide(
                      //                             color: theamcolore),
                      //                         borderRadius:
                      //                             BorderRadius.circular(15),
                      //                       ),
                      //                     ),
                      //                     style: GoogleFonts.roboto(
                      //                         color: notifier.textColor),
                      //                     flagsButtonPadding:
                      //                         EdgeInsets.zero,
                      //                     showCountryFlag: false,
                      //                     showDropdownIcon: false,
                      //                     initialCountryCode: 'IN',
                      //                     dropdownGoogleFonts.roboto: GoogleFonts.roboto(
                      //                         color: notifier.textColor,
                      //                         fontSize: 15),
                      //                     onCountryChanged: (value) {},
                      //                     onChanged: (number) {
                      //                       setState(() {
                      //                         ccodeforgot =
                      //                             number.countryCode;
                      //                       });
                      //                     },
                      //                   ),
                      //                   const SizedBox(
                      //                     height: 20,
                      //                   ),
                      //                   CommonButton(
                      //                       txt1: 'Continue'.tr,
                      //                       containcolore: theamcolore,
                      //                       context: context,
                      //                       onPressed1: () async {
                      //                         if (forgotmobile
                      //                             .text.isEmpty) {
                      //                           Fluttertoast.showToast(
                      //                             msg:
                      //                                 'Enter Mobile Number...!!!'
                      //                                     .tr,
                      //                           );
                      //                         } else {
                      //                           mobilCheckController
                      //                                   .MobileCheckApi(
                      //                                       phone:
                      //                                           forgotmobile
                      //                                               .text,
                      //                                       ccode:
                      //                                           ccodeforgot,
                      //                                       context:
                      //                                           context)
                      //                               .then(
                      //                             (value) {
                      //                               print(
                      //                                   "//////////:---   ${value}");

                      //                               if (value['Result'] ==
                      //                                   false) {
                      //                                 if (smstypeApiController
                      //                                         .smaApiModel!
                      //                                         .message ==
                      //                                     "MSG91") {
                      //                                   masgapiController
                      //                                       .msgApi(
                      //                                           mobilenumber:
                      //                                               ccodeforgot +
                      //                                                   forgotmobile
                      //                                                       .text,
                      //                                           context:
                      //                                               context)
                      //                                       .then(
                      //                                     (value) {
                      //                                       Get.bottomSheet(
                      //                                           Container(
                      //                                         height: 230,
                      //                                         decoration:
                      //                                             BoxDecoration(
                      //                                           color: notifier
                      //                                               .containercolore,
                      //                                           borderRadius: BorderRadius.only(
                      //                                               topRight:
                      //                                                   Radius.circular(
                      //                                                       15),
                      //                                               topLeft:
                      //                                                   Radius.circular(15)),
                      //                                         ),
                      //                                         child:
                      //                                             Padding(
                      //                                           padding: const EdgeInsets
                      //                                               .only(
                      //                                               left:
                      //                                                   15,
                      //                                               right:
                      //                                                   15),
                      //                                           child:
                      //                                               Column(
                      //                                             mainAxisAlignment:
                      //                                                 MainAxisAlignment
                      //                                                     .start,
                      //                                             crossAxisAlignment:
                      //                                                 CrossAxisAlignment
                      //                                                     .start,
                      //                                             children: [
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                               Text(
                      //                                                 'Awesome'
                      //                                                     .tr,
                      //                                                 style: GoogleFonts.roboto(
                      //                                                     color: notifier.textColor,
                      //                                                     fontFamily: 'SofiaProBold',
                      //                                                     fontSize: 20),
                      //                                               ),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     5,
                      //                                               ),
                      //                                               Text(
                      //                                                 'We have sent the OTP to ${ccode}${forgotmobile.text}'
                      //                                                     .tr,
                      //                                                 style: GoogleFonts.roboto(
                      //                                                     color: notifier.textColor,
                      //                                                     fontFamily: "SofiaProBold"),
                      //                                               ),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                               Center(
                      //                                                 child:
                      //                                                     OTPTextField(
                      //                                                   otpFieldStyle:
                      //                                                       OtpFieldStyle(
                      //                                                     enabledBorderColor: Colors.grey.withOpacity(0.4),
                      //                                                   ),
                      //                                                   controller:
                      //                                                       otpController,
                      //                                                   length:
                      //                                                       6,
                      //                                                   width:
                      //                                                       MediaQuery.of(context).size.width,
                      //                                                   textFieldAlignment:
                      //                                                       MainAxisAlignment.spaceAround,
                      //                                                   fieldWidth:
                      //                                                       45,
                      //                                                   fieldStyle:
                      //                                                       FieldStyle.box,
                      //                                                   outlineBorderRadius:
                      //                                                       5,
                      //                                                   contentPadding:
                      //                                                       const EdgeInsets.all(15),
                      //                                                   style: GoogleFonts.roboto(
                      //                                                       fontSize: 17,
                      //                                                       color: notifier.textColor,
                      //                                                       fontFamily: "SofiaProBold"),
                      //                                                   onChanged:
                      //                                                       (pin) {
                      //                                                     setState(() {
                      //                                                       otpvarableforgot = smscode;
                      //                                                     });
                      //                                                   },
                      //                                                   onCompleted:
                      //                                                       (pin) {
                      //                                                     setState(() {
                      //                                                       smscode = pin;
                      //                                                     });
                      //                                                   },
                      //                                                 ),
                      //                                               ),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                               CommonButton(
                      //                                                   txt1: 'VERIFY OTP'
                      //                                                       .tr,
                      //                                                   containcolore:
                      //                                                       theamcolore,
                      //                                                   context:
                      //                                                       context,
                      //                                                   onPressed1:
                      //                                                       () async {
                      //                                                     if (masgapiController.msgApiModel!.otp == otpvarableforgot) {
                      //                                                       Get.bottomSheet(Container(
                      //                                                         height: 250,
                      //                                                         decoration: const BoxDecoration(
                      //                                                           color: Colors.white,
                      //                                                           borderRadius: BorderRadius.only(topRight: Radius.circular(15), topLeft: Radius.circular(15)),
                      //                                                         ),
                      //                                                         child: Padding(
                      //                                                           padding: const EdgeInsets.only(left: 10, right: 10),
                      //                                                           child: Column(
                      //                                                             mainAxisSize: MainAxisSize.min,
                      //                                                             children: <Widget>[
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               Text('Create A New Password'.tr, style: const GoogleFonts.roboto(fontSize: 18, fontFamily: "SofiaProBold", color: Colors.black)),
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               CommonTextfiled2(txt: 'New Password'.tr, controller: newpasswordController, context: context),
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               CommonTextfiled2(txt: 'Confirm Password'.tr, controller: conformpasswordController, context: context),
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               CommonButton(
                      //                                                                   containcolore: theamcolore,
                      //                                                                   txt1: 'Confirm'.tr,
                      //                                                                   context: context,
                      //                                                                   onPressed1: () {
                      //                                                                     if (newpasswordController.text.compareTo(conformpasswordController.text) == 0) {
                      //                                                                       forgotController.forgotApi(context: context, phone: forgotmobile.text, password: conformpasswordController.text, ccode: ccodeforgot).then((value) {
                      //                                                                         // print("++++++$value");
                      //                                                                         // if(value["ResponseCode"] == "200"){
                      //                                                                         //   Get.back();
                      //                                                                         //   Fluttertoast.showToast(
                      //                                                                         //     msg: value["message"],
                      //                                                                         //   );
                      //                                                                         // }else{
                      //                                                                         //
                      //                                                                         //   Fluttertoast.showToast(
                      //                                                                         //     msg: value["message"],
                      //                                                                         //   );
                      //                                                                         //
                      //                                                                         // }
                      //                                                                       });
                      //                                                                     } else {
                      //                                                                       Fluttertoast.showToast(
                      //                                                                         msg: "Please enter current password".tr,
                      //                                                                       );
                      //                                                                     }
                      //                                                                   }),
                      //                                                             ],
                      //                                                           ),
                      //                                                         ),
                      //                                                       ));
                      //                                                     } else {
                      //                                                       Fluttertoast.showToast(msg: "Incorrect OTP. Please try again.".tr);
                      //                                                     }
                      //                                                   }),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                             ],
                      //                                           ),
                      //                                         ),
                      //                                       ));
                      //                                     },
                      //                                   );
                      //                                 } else if (smstypeApiController
                      //                                         .smaApiModel!
                      //                                         .message ==
                      //                                     "Twilio") {
                      //                                   print(
                      //                                       "******* Twilio *******");

                      //                                   twilioapiController
                      //                                       .twilioApi(
                      //                                           mobilenumber:
                      //                                               ccodeforgot +
                      //                                                   forgotmobile
                      //                                                       .text,
                      //                                           context:
                      //                                               context)
                      //                                       .then(
                      //                                     (value) {
                      //                                       Get.bottomSheet(
                      //                                           Container(
                      //                                         height: 230,
                      //                                         decoration: BoxDecoration(
                      //                                             color: notifier
                      //                                                 .containercolore,
                      //                                             borderRadius: BorderRadius.only(
                      //                                                 topRight: Radius.circular(
                      //                                                     15),
                      //                                                 topLeft:
                      //                                                     Radius.circular(15))),
                      //                                         child:
                      //                                             Padding(
                      //                                           padding: const EdgeInsets
                      //                                               .only(
                      //                                               left:
                      //                                                   15,
                      //                                               right:
                      //                                                   15),
                      //                                           child:
                      //                                               Column(
                      //                                             mainAxisAlignment:
                      //                                                 MainAxisAlignment
                      //                                                     .start,
                      //                                             crossAxisAlignment:
                      //                                                 CrossAxisAlignment
                      //                                                     .start,
                      //                                             children: [
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                               Text(
                      //                                                 'Awesome'
                      //                                                     .tr,
                      //                                                 style: GoogleFonts.roboto(
                      //                                                     color: notifier.textColor,
                      //                                                     fontFamily: 'SofiaProBold',
                      //                                                     fontSize: 20),
                      //                                               ),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     5,
                      //                                               ),
                      //                                               Text(
                      //                                                 'We have sent the OTP to ${ccode}${forgotmobile.text}'
                      //                                                     .tr,
                      //                                                 style: GoogleFonts.roboto(
                      //                                                     color: notifier.textColor,
                      //                                                     fontFamily: "SofiaProBold"),
                      //                                               ),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                               Center(
                      //                                                 child:
                      //                                                     OTPTextField(
                      //                                                   otpFieldStyle:
                      //                                                       OtpFieldStyle(
                      //                                                     enabledBorderColor: Colors.grey.withOpacity(0.4),
                      //                                                   ),
                      //                                                   controller:
                      //                                                       otpController,
                      //                                                   length:
                      //                                                       6,
                      //                                                   width:
                      //                                                       MediaQuery.of(context).size.width,
                      //                                                   textFieldAlignment:
                      //                                                       MainAxisAlignment.spaceAround,
                      //                                                   fieldWidth:
                      //                                                       45,
                      //                                                   fieldStyle:
                      //                                                       FieldStyle.box,
                      //                                                   outlineBorderRadius:
                      //                                                       5,
                      //                                                   contentPadding:
                      //                                                       const EdgeInsets.all(15),
                      //                                                   style: GoogleFonts.roboto(
                      //                                                       fontSize: 17,
                      //                                                       color: notifier.textColor,
                      //                                                       fontFamily: "SofiaProBold"),
                      //                                                   onChanged:
                      //                                                       (pin) {
                      //                                                     setState(() {
                      //                                                       otpvarableforgot = smscode;
                      //                                                     });
                      //                                                     // otpvarable = int.parse(smscode);
                      //                                                   },
                      //                                                   onCompleted:
                      //                                                       (pin) {
                      //                                                     setState(() {
                      //                                                       smscode = pin;
                      //                                                     });
                      //                                                   },
                      //                                                 ),
                      //                                               ),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                               CommonButton(
                      //                                                   txt1: 'VERIFY OTP'
                      //                                                       .tr,
                      //                                                   containcolore:
                      //                                                       theamcolore,
                      //                                                   context:
                      //                                                       context,
                      //                                                   onPressed1:
                      //                                                       () async {
                      //                                                     if (twilioapiController.twilioApiModel!.otp == otpvarableforgot) {
                      //                                                       Get.bottomSheet(Container(
                      //                                                         height: 250,
                      //                                                         decoration: const BoxDecoration(
                      //                                                           color: Colors.white,
                      //                                                           borderRadius: BorderRadius.only(topRight: Radius.circular(15), topLeft: Radius.circular(15)),
                      //                                                         ),
                      //                                                         child: Padding(
                      //                                                           padding: const EdgeInsets.only(left: 10, right: 10),
                      //                                                           child: Column(
                      //                                                             mainAxisSize: MainAxisSize.min,
                      //                                                             children: <Widget>[
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               Text('Create A New Password'.tr, style: const GoogleFonts.roboto(fontSize: 18, fontFamily: "SofiaProBold", color: Colors.black)),
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               CommonTextfiled2(txt: 'New Password'.tr, controller: newpasswordController, context: context),
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               CommonTextfiled2(txt: 'Confirm Password'.tr, controller: conformpasswordController, context: context),
                      //                                                               const SizedBox(
                      //                                                                 height: 15,
                      //                                                               ),
                      //                                                               CommonButton(
                      //                                                                   containcolore: theamcolore,
                      //                                                                   txt1: 'Confirm'.tr,
                      //                                                                   context: context,
                      //                                                                   onPressed1: () {
                      //                                                                     if (newpasswordController.text.compareTo(conformpasswordController.text) == 0) {
                      //                                                                       forgotController.forgotApi(context: context, phone: forgotmobile.text, password: conformpasswordController.text, ccode: ccodeforgot).then((value) {
                      //                                                                         print("++++++$value");
                      //                                                                         if (value["ResponseCode"] == "200") {
                      //                                                                           Get.back();
                      //                                                                           Fluttertoast.showToast(
                      //                                                                             msg: value["message"],
                      //                                                                           );
                      //                                                                         } else {
                      //                                                                           Fluttertoast.showToast(
                      //                                                                             msg: value["message"],
                      //                                                                           );
                      //                                                                         }
                      //                                                                       });
                      //                                                                     } else {
                      //                                                                       Fluttertoast.showToast(
                      //                                                                         msg: "Please enter current password".tr,
                      //                                                                       );
                      //                                                                     }
                      //                                                                   }),
                      //                                                             ],
                      //                                                           ),
                      //                                                         ),
                      //                                                       ));
                      //                                                     } else {
                      //                                                       Fluttertoast.showToast(msg: "Incorrect OTP. Please try again.".tr);
                      //                                                     }
                      //                                                   }),
                      //                                               const SizedBox(
                      //                                                 height:
                      //                                                     20,
                      //                                               ),
                      //                                             ],
                      //                                           ),
                      //                                         ),
                      //                                       ));
                      //                                     },
                      //                                   );
                      //                                 } else if (smstypeApiController
                      //                                         .smaApiModel!
                      //                                         .message ==
                      //                                     "No Auth") {
                      //                                   Get.bottomSheet(
                      //                                       Container(
                      //                                     height: 250,
                      //                                     decoration:
                      //                                         const BoxDecoration(
                      //                                       color: Colors
                      //                                           .white,
                      //                                       borderRadius: BorderRadius.only(
                      //                                           topRight: Radius
                      //                                               .circular(
                      //                                                   15),
                      //                                           topLeft: Radius
                      //                                               .circular(
                      //                                                   15)),
                      //                                     ),
                      //                                     child: Padding(
                      //                                       padding:
                      //                                           const EdgeInsets
                      //                                               .only(
                      //                                               left:
                      //                                                   10,
                      //                                               right:
                      //                                                   10),
                      //                                       child: Column(
                      //                                         mainAxisSize:
                      //                                             MainAxisSize
                      //                                                 .min,
                      //                                         children: <Widget>[
                      //                                           const SizedBox(
                      //                                             height:
                      //                                                 15,
                      //                                           ),
                      //                                           Text(
                      //                                               'Create A New Password'
                      //                                                   .tr,
                      //                                               style: const GoogleFonts.roboto(
                      //                                                   fontSize:
                      //                                                       18,
                      //                                                   fontFamily:
                      //                                                       "SofiaProBold",
                      //                                                   color:
                      //                                                       Colors.black)),
                      //                                           const SizedBox(
                      //                                             height:
                      //                                                 15,
                      //                                           ),
                      //                                           CommonTextfiled2(
                      //                                               txt: 'New Password'
                      //                                                   .tr,
                      //                                               controller:
                      //                                                   newpasswordController,
                      //                                               context:
                      //                                                   context),
                      //                                           const SizedBox(
                      //                                             height:
                      //                                                 15,
                      //                                           ),
                      //                                           CommonTextfiled2(
                      //                                               txt: 'Confirm Password'
                      //                                                   .tr,
                      //                                               controller:
                      //                                                   conformpasswordController,
                      //                                               context:
                      //                                                   context),
                      //                                           const SizedBox(
                      //                                             height:
                      //                                                 15,
                      //                                           ),
                      //                                           CommonButton(
                      //                                               containcolore:
                      //                                                   theamcolore,
                      //                                               txt1: 'Confirm'
                      //                                                   .tr,
                      //                                               context:
                      //                                                   context,
                      //                                               onPressed1:
                      //                                                   () {
                      //                                                 if (newpasswordController.text.compareTo(conformpasswordController.text) ==
                      //                                                     0) {
                      //                                                   forgotController.forgotApi(context: context, phone: forgotmobile.text, password: conformpasswordController.text, ccode: ccodeforgot).then((value) {
                      //                                                     print("++++++$value");
                      //                                                     if (value["ResponseCode"] == 200) {
                      //                                                       Get.back();
                      //                                                       Fluttertoast.showToast(
                      //                                                         msg: value["message"],
                      //                                                       );
                      //                                                     } else {
                      //                                                       Fluttertoast.showToast(
                      //                                                         msg: value["message"],
                      //                                                       );
                      //                                                     }
                      //                                                   });
                      //                                                 } else {
                      //                                                   Fluttertoast.showToast(
                      //                                                     msg: "Please enter current password".tr,
                      //                                                   );
                      //                                                 }
                      //                                               }),
                      //                                         ],
                      //                                       ),
                      //                                     ),
                      //                                   ));
                      //                                 } else {
                      //                                   Fluttertoast.showToast(
                      //                                       msg:
                      //                                           "No Service"
                      //                                               .tr);
                      //                                 }
                      //                               } else {
                      //                                 Fluttertoast
                      //                                     .showToast(
                      //                                   msg:
                      //                                       "${value['message']}",
                      //                                 );
                      //                               }
                      //                             },
                      //                           );
                      //                         }
                      //                       }),
                      //                   const SizedBox(
                      //                     height: 20,
                      //                   ),
                      //                 ],
                      //               ),
                      //             ),
                      //           ));
                      //         },
                      //         child: Center(
                      //           child: Text('Forgot Password ?'.tr,
                      //               style: GoogleFonts.roboto(
                      //                   color: notifier.textColor,
                      //                   fontFamily: "SofiaProBold",
                      //                   fontSize: 14)),
                      //         )),
                      //   ],
                      // ),
                      SizedBox(
                        height: 15,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            islogincontroller == true
                ? BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                    child: Container(
                        height: Get.height,
                        width: Get.width,
                        alignment: Alignment.center,
                        child: Center(
                          child: CircularProgressIndicator(color: theamcolor),
                        )),
                  )
                : SizedBox()
            // islogincontroller == false ? Center(child: CircularProgressIndicator(color: Colors.grey),) : SizedBox()
          ],
        ),
      ),
    );
  }
}

class Slide {
  String image;
  String heading;
  String subtext;

  Slide(this.image, this.heading, this.subtext);
}

class provider {
  static String discover = "Milk made modern!".tr;
  static String healthy =
      "Our app combines the convenience of technology with the tradition of the milkman"
          .tr;
  static String order = "Never miss a delivery again!".tr;
  static String orderthe =
      "With our app, you'll receive real-time notifications about your milk deliveries"
          .tr;
  static String lets = "Milk at your fingertips!".tr;
  static String cooking =
      "order fresh milk and dairy products for delivery straight to your doorstep"
          .tr;
  static String getstart = "Get Started".tr;
  static String skip = "Skip".tr;
  static String next = "Next".tr;
}

const double _kCurveHeight = 35;

class ShapesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path();
    p.lineTo(0, size.height - _kCurveHeight);
    p.relativeQuadraticBezierTo(
        size.width / 2, 2 * _kCurveHeight, size.width, 0);
    p.lineTo(size.width, 0);
    p.close();

    canvas.drawPath(p, Paint()..color = Colors.red);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return true;
  }
}
