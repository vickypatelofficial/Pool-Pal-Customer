// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';
import 'dart:io';

import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:lottie/lottie.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/main.dart';

import '../api_code/coupon_payment_api_contoller.dart';
import '../api_code/refer_and_earn_api.dart';
import '../api_code/wallet_banner_controller.dart';
import '../api_code/wallet_report_controller.dart';
import '../api_code/wallete_api_controller.dart';
import '../api_model/wallet_banner_model.dart';
import '../common_code/app_bar_back_button.dart';
import '../common_code/colore_screen.dart';
import '../payment_screen/razorpay.dart';
import '../payment_screen/webview.dart';

TextEditingController walletController = TextEditingController();
String currencybol = "";
// Stores active bonus amount so handlePaymentSuccess can pass it to the API
double walletBonusAmount = 0;

class TopUpScreen extends StatefulWidget {
  const TopUpScreen({super.key});

  @override
  State<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends State<TopUpScreen> {
  WalletApiController walletApiController = Get.put(WalletApiController());

  WalletReportApiController walletReportApiController =
      Get.put(WalletReportApiController());
  PaymentGetApiController paymentGetApiController =
      Get.put(PaymentGetApiController());
  referandearnApiController referEarnController =
      Get.put(referandearnApiController());
  WalletBannerController walletBannerController =
      Get.put(WalletBannerController());
  // PayStackPayMentApiController payStackPayMentApiController = Get.put(PayStackPayMentApiController());

  int _lastKnownNavIndex = -1;

  @override
  void initState() {
    super.initState();
    getPackage();
    razorPayClass.initiateRazorPay(
        handlePaymentSuccess: handlePaymentSuccess,
        handlePaymentError: handlePaymentError,
        handleExternalWallet: handleExternalWallet);
    // Eagerly load payment gateways and wallet banners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        paymentGetApiController.paymentlistApi(context);
        walletBannerController.fetchBanners();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh APIs every time the Wallet tab (index 2) becomes active.
    // listen: true ensures this method is called whenever BottomNavProvider notifies.
    final nav = Provider.of<BottomNavProvider>(context, listen: true);
    if (nav.currentIndex == 2 && _lastKnownNavIndex != 2) {
      // Use addPostFrameCallback to avoid calling async during build phase
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) datagetfunction();
      });
    }
    _lastKnownNavIndex = nav.currentIndex;
  }

  PackageInfo? packageInfo;
  String? appName;
  String? packageName;

  void getPackage() async {
    packageInfo = await PackageInfo.fromPlatform();

    appName = packageInfo!.appName;

    packageName = packageInfo!.packageName;

    setState(() {});
  }

  int payment = -1;
  String selectedOption = '';
  String selectBoring = "";

  var decodeUid;
  var userid;
  var currencyy;

  datagetfunction() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    var currency = preferences.getString("currenci");

    // Check if user data exists before parsing
    if (uid == null || uid.isEmpty) {
      print("User not logged in - uid is null");
      return;
    }

    decodeUid = jsonDecode(uid);
    userid = decodeUid['id'];

    // Handle currency with default value
    if (currency != null && currency.isNotEmpty) {
      currencyy = jsonDecode(currency);
      currencybol = currencyy;
    } else {
      currencyy = "₹";
      currencybol = "₹";
    }

    print("++ userid ++:---  ${userid}");
    print("++ currencyy ++:---  ${currencyy}");

    walletReportApiController.walletreportApi(uid: userid.toString());
    referEarnController.referapi(uid: userid.toString());
    paymentGetApiController.paymentlistApi(context);
    walletBannerController.fetchBanners();
    // currencybol = currency1;
    // print("******hello cureency++++:--- ${currencybol}");
  }

  @override
  void dispose() {
    walletReportApiController.isLoading = true;
    // TODO: implement dispose
    super.dispose();
  }

  RazorPayClass razorPayClass = RazorPayClass();
  // HomeApiController homeApiController = Get.put(HomeApiController());

  void handlePaymentSuccess(PaymentSuccessResponse response) {
    walletApiController
        .walletaddapi(
            amount: walletController.text,
            uid: userid.toString(),
            payment_id: "${selectpaymentid}",
            bonusAmount: walletBonusAmount,
            context: context)
        .then((value) {
      walletBonusAmount = 0; // reset after use
      walletReportApiController.walletreportApi(uid: userid.toString());
      // homeApiController.homeApi(uid: userdata['id'],latitude: lathome.toString(),logitude: longhome.toString());
    });

    showAppToast('SUCCESS PAYMENT : ${response.paymentId}',
        timeInSecForIosWeb: 4);
  }

  void handlePaymentError(PaymentFailureResponse response) {
    Fluttertoast.showToast(
        msg: 'ERROR HERE: ${response.code} - ${response.message}',
        timeInSecForIosWeb: 4);
  }

  void handleExternalWallet(ExternalWalletResponse response) {
    showAppToast('EXTERNAL_WALLET IS: ${response.walletName}',
        timeInSecForIosWeb: 4);
  }

  Widget _buildTransactionList(
      WalletReportApiController walletReportApiController) {
    final walletData =
        walletReportApiController.walletReportApiModel?.walletData;
    if (walletData == null || walletData.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/MoneyWavy.png',
                width: 90,
                height: 90,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                'No transactions yet'.tr,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Top up your wallet to get started.\nYour transaction history will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: Colors.grey.shade500,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final preview = walletData.take(5).toList();
    return Column(
      children: List.generate(preview.length, (index) {
        final d = preview[index];
        final title = (d.type != null && d.type!.isNotEmpty)
            ? d.type!
            : (d.pname ?? 'Transaction');
        final subtitle = d.pname ?? '';
        final time = d.date ?? '';
        final amount = double.tryParse(d.amount ?? '0') ?? 0;
        final isCredit = d.status != '2';
        return Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: walletTransactionTile(
            title: title,
            subtitle: subtitle,
            time: time,
            amount: amount,
            isCredit: isCredit,
          ),
        );
      }),
    );
  }

  void _showAllTransactions(
      BuildContext context, WalletReportApiController controller) {
    final walletData = controller.walletReportApiModel?.walletData ?? [];
    final notifier = Provider.of<ColorNotifier>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: notifier.isDark ? const Color(0xff111827) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      'All Transactions'.tr,
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: notifier.textColor,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${walletData.length} ${'records'.tr}',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Colors.grey.shade200),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: walletData.length,
                  itemBuilder: (_, index) {
                    final d = walletData[index];
                    final title = (d.type != null && d.type!.isNotEmpty)
                        ? d.type!
                        : (d.pname ?? 'Transaction');
                    final subtitle = d.pname ?? '';
                    final time = d.date ?? '';
                    final amount = double.tryParse(d.amount ?? '0') ?? 0;
                    final isCredit = d.status != '2';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: walletTransactionTile(
                        title: title,
                        subtitle: subtitle,
                        time: time,
                        amount: amount,
                        isCredit: isCredit,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String amountvarable = "";
  int selectpaymentid = 0;

  void _openAddMoneySheet({WalletBanner? preselectedBanner}) {
    showModalBottomSheet(
      context: _scaffoldContext,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => WalletPaymentBottomSheet(
        razorPayClass: razorPayClass,
        paymentGetApiController: paymentGetApiController,
        decodeUid: decodeUid,
        preselectedBanner: preselectedBanner,
        onPaymentIdSelected: (id) {
          selectpaymentid = id;
        },
      ),
    );
  }

  ColorNotifier notifier = ColorNotifier();
  late BuildContext _scaffoldContext;

  @override
  Widget build(BuildContext context) {
    _scaffoldContext = context;
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: buildAppBarBackButton(context: context),
        backgroundColor: const Color(0xFFF8F9FB),
        title: Text(
          "Wallet".tr,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            color: const Color(0xFF111827),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: GetBuilder<WalletReportApiController>(
          builder: (walletReportApiController) {
            return
                // walletReportApiController.isLoading
                //     ? Center(
                //         child: CircularProgressIndicator(
                //         color: theamcolore,
                //       ))
                //     :
                Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(builder: (context) {
                    double? value;
                    try {
                      value = double.parse(walletReportApiController
                              .walletReportApiModel?.walletAmount ??
                          '0');
                    } catch (e) {
                      value = 0;
                    }
                    return walletBalanceHeader(
                      value,
                      () => _openAddMoneySheet(),
                    );
                  }),

                  // Promotional banners
                  GetBuilder<WalletBannerController>(
                    builder: (bannerCtrl) {
                      if (bannerCtrl.banners.isEmpty) return const SizedBox();
                      return Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: WalletBannerCarousel(
                          banners: bannerCtrl.banners,
                          currency: currencybol.isEmpty ? '₹' : currencybol,
                          onBannerTap: (banner) {
                            if (banner.hasOffer) {
                              walletController.text =
                                  banner.rechargeAmount!.toStringAsFixed(0);
                            }
                            _openAddMoneySheet(preselectedBanner: banner);
                          },
                        ),
                      );
                    },
                  ),

                  GetBuilder<referandearnApiController>(
                    builder: (referCtrl) {
                      final referData =
                          referCtrl.referAndEarnApiModel?.referData;
                      // Use isNotEmpty check because API can return "" (empty string, not null)
                      final apiCode = referData?.referralCode ?? '';
                      final fallbackCode =
                          decodeUid?['referral_code']?.toString() ?? '';
                      final code = apiCode.isNotEmpty ? apiCode : fallbackCode;
                      final credit = referData?.referCredit ?? '';
                      return referEarnCard(
                        referralCode: code,
                        referCredit: credit,
                        currency: currencybol.isEmpty ? "₹" : currencybol,
                        onShare: (shareOrigin) {
                          if (code.isNotEmpty && credit.toString().isNotEmpty) {
                            Share.share(
                              "🚖 Hey! I use Pool Pal for affordable rides — and you should too!\n\n"
                              "Use my referral code when you sign up and we both get ${currencybol.isNotEmpty ? currencybol : '₹'}$credit wallet bonus.\n\n"
                              "🎁 Your referral code: $code\n\n"
                              "👉 Download Pool Pal now and enter code $code at signup to claim your reward!",
                              sharePositionOrigin: shareOrigin,
                            );
                          } else if (code.isNotEmpty) {
                            Share.share(
                              "🚖 Hey! I use Pool Pal for affordable rides — and you should too!\n\n"
                              "Use my referral code when you sign up and earn a wallet bonus.\n\n"
                              "🎁 Your referral code: $code\n\n"
                              "👉 Download Pool Pal now and enter code $code at signup to claim your reward!",
                              sharePositionOrigin: shareOrigin,
                            );
                          } else {
                            Share.share(
                              "🚖 Hey! I use Pool Pal for affordable, reliable rides.\n\n"
                              "Download the app and get a bonus on your first ride!\n\n"
                              "👉 Download Pool Pal now and start saving on every trip!",
                              sharePositionOrigin: shareOrigin,
                            );
                          }
                        },
                      );
                    },
                  ),

                  // BalanceCard(
                  //   totalBalance: 0,
                  //   onTopUpPressed: () {
                  //     showModalBottomSheet(
                  //       context: context,
                  //       isScrollControlled:
                  //           true, // Allows the bottom sheet to take full height if needed
                  //       shape: RoundedRectangleBorder(
                  //         borderRadius:
                  //             BorderRadius.vertical(top: Radius.circular(20.0)),
                  //       ),
                  //       builder: (BuildContext context) {
                  //         return WalletPaymentBottomSheet();
                  //       },
                  //     );
                  //   },
                  // ),
                  SizedBox(
                    height: 2.h,
                  ),
                  // Row(
                  //   children: [
                  //     Column(
                  //       crossAxisAlignment: CrossAxisAlignment.start,
                  //       children: [
                  //         Text(
                  //           "Total Balance".tr,
                  //           style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //               color: notifier.textColor),
                  //         ),
                  //         walletReportApiController
                  //                     .walletReportApiModel?.walletAmount ==
                  //                 null
                  //             ? Text(
                  //                 "${currencyy}0",
                  //                 style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                     fontSize: 35,
                  //                     fontWeight: FontWeight.bold,
                  //                     color: notifier.textColor),
                  //               )
                  //             : Text(
                  //                 "${currencyy}${walletReportApiController.walletReportApiModel?.walletAmount}",
                  //                 style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                     fontSize: 35,
                  //                     fontWeight: FontWeight.bold,
                  //                     color: notifier.textColor),
                  //               ),
                  //       ],
                  //     ),
                  //     const Spacer(),
                  //     InkWell(
                  //       onTap: () {
                  //         selectedOption = '';
                  //         selectBoring = "";
                  //         walletController.clear();
                  //         Get.bottomSheet(
                  //           isScrollControlled: true,
                  //           StatefulBuilder(
                  //             builder: (context, setState) {
                  //               return Padding(
                  //                 padding: const EdgeInsets.only(top: 150),
                  //                 child: Container(
                  //                   decoration: BoxDecoration(
                  //                     color: notifier.containercolore,
                  //                     borderRadius: BorderRadius.only(
                  //                         topRight: Radius.circular(15),
                  //                         topLeft: Radius.circular(15)),
                  //                   ),
                  //                   child: Padding(
                  //                     padding: const EdgeInsets.only(
                  //                         left: 10, right: 10, top: 10),
                  //                     child: Column(
                  //                       mainAxisAlignment:
                  //                           MainAxisAlignment.start,
                  //                       crossAxisAlignment:
                  //                           CrossAxisAlignment.start,
                  //                       mainAxisSize: MainAxisSize.min,
                  //                       children: <Widget>[
                  //                         const SizedBox(
                  //                           height: 10,
                  //                         ),
                  //                         Padding(
                  //                           padding: const EdgeInsets.only(
                  //                               left: 6, right: 6),
                  //                           child: Text(
                  //                               'Add Wallet Amount'.tr,
                  //                               style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                                   color: theamcolore,
                  //                                   fontSize: 15,
                  //                                   fontWeight:
                  //                                       FontWeight.bold)),
                  //                         ),
                  //                         const SizedBox(
                  //                           height: 10,
                  //                         ),
                  //                         Padding(
                  //                           padding:
                  //                               const EdgeInsets.symmetric(
                  //                                   horizontal: 10),
                  //                           child: SizedBox(
                  //                             height: 45,
                  //                             child: TextFormField(
                  //                               controller:
                  //                                   walletController,
                  //                               cursorColor: Colors.black,
                  //                               keyboardType:
                  //                                   TextInputType.number,
                  //                               onChanged: (value) {
                  //                                 setState(() {
                  //                                   amountvarable = value;
                  //                                 });
                  //                                 print(
                  //                                     "*****::--(${amountvarable})");
                  //                               },
                  //                               style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                                   fontSize: 14,
                  //                                   color:
                  //                                       notifier.textColor),
                  //                               decoration: InputDecoration(
                  //                                 contentPadding:
                  //                                     const EdgeInsets.only(
                  //                                         top: 15),
                  //                                 focusedBorder:
                  //                                     OutlineInputBorder(
                  //                                   borderRadius:
                  //                                       BorderRadius
                  //                                           .circular(10),
                  //                                   borderSide: BorderSide(
                  //                                     color: Colors.grey
                  //                                         .withOpacity(0.4),
                  //                                   ),
                  //                                 ),
                  //                                 border:
                  //                                     OutlineInputBorder(
                  //                                   borderRadius:
                  //                                       BorderRadius
                  //                                           .circular(10),
                  //                                   borderSide: BorderSide(
                  //                                     color: Colors.grey
                  //                                         .withOpacity(0.4),
                  //                                   ),
                  //                                 ),
                  //                                 enabledBorder:
                  //                                     OutlineInputBorder(
                  //                                   borderRadius:
                  //                                       BorderRadius
                  //                                           .circular(10),
                  //                                   borderSide: BorderSide(
                  //                                     color: Colors.grey
                  //                                         .withOpacity(0.4),
                  //                                   ),
                  //                                 ),
                  //                                 prefixIcon: SizedBox(
                  //                                   height: 20,
                  //                                   child: Padding(
                  //                                     padding:
                  //                                         const EdgeInsets
                  //                                             .symmetric(
                  //                                             vertical: 14),
                  //                                     child:
                  //                                         SvgPicture.asset(
                  //                                       "assets/svgpicture/wallet.svg",
                  //                                       width: 20,
                  //                                       color: notifier
                  //                                           .textColor,
                  //                                     ),
                  //                                   ),
                  //                                 ),
                  //                                 hintText:
                  //                                     "Enter Amount".tr,
                  //                                 hintStyle:
                  //                                     TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                                   color: Colors.grey,
                  //                                 ),
                  //                               ),
                  //                             ),
                  //                           ),
                  //                         ),
                  //                         const SizedBox(
                  //                           height: 10,
                  //                         ),
                  //                         Padding(
                  //                           padding: const EdgeInsets.only(
                  //                               left: 6, right: 6),
                  //                           child: Text(
                  //                               'Select Payment Method'.tr,
                  //                               style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                                   color: Colors.grey,
                  //                                   fontWeight:
                  //                                       FontWeight.bold,
                  //                                   fontSize: 12)),
                  //                         ),
                  //                         const SizedBox(
                  //                           height: 0,
                  //                         ),
                  //                         Expanded(
                  //                           child: ListView.separated(
                  //                               separatorBuilder:
                  //                                   (context, index) {
                  //                                 return const SizedBox(
                  //                                   width: 0,
                  //                                 );
                  //                               },
                  //                               shrinkWrap: true,
                  //                               scrollDirection:
                  //                                   Axis.vertical,
                  //                               itemCount:
                  //                                   paymentGetApiController
                  //                                       .paymentgetwayapi!
                  //                                       .paymentList!
                  //                                       .length,
                  //                               itemBuilder:
                  //                                   (BuildContext context,
                  //                                       int index) {
                  //                                 return InkWell(
                  //                                   onTap:
                  //                                       walletController
                  //                                               .text
                  //                                               .isEmpty
                  //                                           ? () {
                  //                                               Fluttertoast
                  //                                                   .showToast(
                  //                                                 msg: "Enter Amount!!!"
                  //                                                     .tr,
                  //                                               );
                  //                                             }
                  //                                           : () {
                  //                                               setState(
                  //                                                   () {
                  //                                                 payment =
                  //                                                     index;
                  //                                                 selectpaymentid = paymentGetApiController
                  //                                                     .paymentgetwayapi!
                  //                                                     .paymentList![
                  //                                                         payment]
                  //                                                     .id!;
                  //                                                 print(
                  //                                                     "+++selectpaymentid+++:--${selectpaymentid}");
                  //                                               });
                  //                                               if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   1) {
                  //                                                 razorPayClass.openCheckout(
                  //                                                     key: paymentGetApiController
                  //                                                         .paymentgetwayapi!
                  //                                                         .paymentList![
                  //                                                             0]
                  //                                                         .attribute
                  //                                                         .toString(),
                  //                                                     amount:
                  //                                                         '${double.parse(walletController.text)}',
                  //                                                     number:
                  //                                                         '${decodeUid['phone']}',
                  //                                                     name:
                  //                                                         '${decodeUid['email']}');
                  //                                                 Get.back();
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   2) {
                  //                                                 print(
                  //                                                     "paypal");
                  //                                                 Navigator.push(
                  //                                                     context,
                  //                                                     MaterialPageRoute(
                  //                                                       builder: (context) =>
                  //                                                           PaymentWebVIew(
                  //                                                         initialUrl: "${Config.imageurl}payment/paypal-payment?amount=100&uid=20&request_id=158",
                  //                                                         navigationDelegate: (request) async {
                  //                                                           final uri = Uri.parse(request.url);
                  //                                                           print("Navigating to URL: ${request.url}");
                  //                                                           print("Parsed URI: $uri");

                  //                                                           // Check the status parameter instead of Result
                  //                                                           final status = uri.queryParameters["status"];
                  //                                                           print("Hello Status:---- $status");

                  //                                                           if (status == null) {
                  //                                                             print("No status parameter found.");
                  //                                                           } else {
                  //                                                             print("Status parameter: $status");
                  //                                                             if (status == "success") {
                  //                                                               print("Purchase successful.");
                  //                                                               // walletApiController.walletaddapi(wallet: walletController.text, uid: userdata['id'],context: context).then((value) {
                  //                                                               //   walletReportApiController.walletreportApi(uid: userdata['id']);
                  //                                                               // });
                  //                                                               return NavigationDecision.prevent;
                  //                                                             } else {
                  //                                                               print("Purchase failed with status: $status.");
                  //                                                               Navigator.pop(context);
                  //                                                               Fluttertoast.showToast(msg: status, timeInSecForIosWeb: 4);
                  //                                                               return NavigationDecision.prevent;
                  //                                                             }
                  //                                                           }
                  //                                                           return NavigationDecision.navigate;
                  //                                                         },
                  //                                                       ),
                  //                                                     ));
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   3) {
                  //                                                 print(
                  //                                                     "Stripe");
                  //                                                 Navigator.push(
                  //                                                     context,
                  //                                                     MaterialPageRoute(
                  //                                                       builder: (context) =>
                  //                                                           PaymentWebVIew(
                  //                                                         initialUrl: "${Config.imageurl}payment/strip-payment?amount=100&uid=20&request_id=158",
                  //                                                         navigationDelegate: (request) async {
                  //                                                           final uri = Uri.parse(request.url);
                  //                                                           print("Navigating to URL: ${request.url}");
                  //                                                           print("Parsed URI: $uri");

                  //                                                           // Check the status parameter instead of Result
                  //                                                           final status = uri.queryParameters["status"];
                  //                                                           print("Hello Status:---- $status");

                  //                                                           if (status == null) {
                  //                                                             print("No status parameter found.");
                  //                                                           } else {
                  //                                                             print("Status parameter: $status");
                  //                                                             if (status == "success") {
                  //                                                               print("Purchase successful.");
                  //                                                               // walletApiController.walletaddapi(wallet: walletController.text, uid: userdata['id'],context: context).then((value) {
                  //                                                               //   walletReportApiController.walletreportApi(uid: userdata['id']);
                  //                                                               // });
                  //                                                               return NavigationDecision.prevent;
                  //                                                             } else {
                  //                                                               print("Purchase failed with status: $status.");
                  //                                                               Navigator.pop(context);
                  //                                                               Fluttertoast.showToast(msg: status, timeInSecForIosWeb: 4);
                  //                                                               return NavigationDecision.prevent;
                  //                                                             }
                  //                                                           }
                  //                                                           return NavigationDecision.navigate;
                  //                                                         },
                  //                                                       ),
                  //                                                     ));
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   4) {
                  //                                                 print(
                  //                                                     "PayStack");
                  //                                                 Navigator.push(
                  //                                                     context,
                  //                                                     MaterialPageRoute(
                  //                                                       builder: (context) =>
                  //                                                           PaymentWebVIew(
                  //                                                         initialUrl: "${Config.imageurl}payment/paystack-payment?amount=100&uid=20&request_id=158",
                  //                                                         navigationDelegate: (request) async {
                  //                                                           final uri = Uri.parse(request.url);
                  //                                                           print("Navigating to URL: ${request.url}");
                  //                                                           print("Parsed URI: $uri");

                  //                                                           // Check the status parameter instead of Result
                  //                                                           final status = uri.queryParameters["status"];
                  //                                                           print("Hello Status:---- $status");

                  //                                                           if (status == null) {
                  //                                                             print("No status parameter found.");
                  //                                                           } else {
                  //                                                             print("Status parameter: $status");
                  //                                                             if (status == "success") {
                  //                                                               print("Purchase successful.");
                  //                                                               // walletApiController.walletaddapi(wallet: walletController.text, uid: userdata['id'],context: context).then((value) {
                  //                                                               //   walletReportApiController.walletreportApi(uid: userdata['id']);
                  //                                                               // });
                  //                                                               return NavigationDecision.prevent;
                  //                                                             } else {
                  //                                                               print("Purchase failed with status: $status.");
                  //                                                               Navigator.pop(context);
                  //                                                               Fluttertoast.showToast(msg: status, timeInSecForIosWeb: 4);
                  //                                                               return NavigationDecision.prevent;
                  //                                                             }
                  //                                                           }
                  //                                                           return NavigationDecision.navigate;
                  //                                                         },
                  //                                                       ),
                  //                                                     ));
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   5) {
                  //                                                 print(
                  //                                                     "FlutterWave");
                  //                                                 Navigator.push(
                  //                                                     context,
                  //                                                     MaterialPageRoute(
                  //                                                       builder: (context) =>
                  //                                                           PaymentWebVIew(
                  //                                                         initialUrl: "${Config.imageurl}payment/flutterwave-payment?amount=100&uid=20&request_id=158",
                  //                                                         navigationDelegate: (request) async {
                  //                                                           final uri = Uri.parse(request.url);
                  //                                                           print("Navigating to URL: ${request.url}");
                  //                                                           print("Parsed URI: $uri");

                  //                                                           // Check the status parameter instead of Result
                  //                                                           final status = uri.queryParameters["status"];
                  //                                                           print("Hello Status:---- $status");

                  //                                                           if (status == null) {
                  //                                                             print("No status parameter found.");
                  //                                                           } else {
                  //                                                             print("Status parameter: $status");
                  //                                                             if (status == "success") {
                  //                                                               print("Purchase successful.");
                  //                                                               // walletApiController.walletaddapi(wallet: walletController.text, uid: userdata['id'],context: context).then((value) {
                  //                                                               //   walletReportApiController.walletreportApi(uid: userdata['id']);
                  //                                                               // });
                  //                                                               return NavigationDecision.prevent;
                  //                                                             } else {
                  //                                                               print("Purchase failed with status: $status.");
                  //                                                               Navigator.pop(context);
                  //                                                               Fluttertoast.showToast(msg: status, timeInSecForIosWeb: 4);
                  //                                                               return NavigationDecision.prevent;
                  //                                                             }
                  //                                                           }
                  //                                                           return NavigationDecision.navigate;
                  //                                                         },
                  //                                                       ),
                  //                                                     ));
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   6) {
                  //                                                 print(
                  //                                                     "SenangPay");
                  //                                                 Navigator.push(
                  //                                                     context,
                  //                                                     MaterialPageRoute(
                  //                                                       builder: (context) =>
                  //                                                           PaymentWebVIew(
                  //                                                         initialUrl: "${Config.imageurl}payment/senangpay-payment?amount=100&uid=20&request_id=158",
                  //                                                         navigationDelegate: (request) async {
                  //                                                           final uri = Uri.parse(request.url);
                  //                                                           print("Navigating to URL: ${request.url}");
                  //                                                           print("Parsed URI: $uri");

                  //                                                           // Check the status parameter instead of Result
                  //                                                           final status = uri.queryParameters["status"];
                  //                                                           print("Hello Status:---- $status");

                  //                                                           if (status == null) {
                  //                                                             print("No status parameter found.");
                  //                                                           } else {
                  //                                                             print("Status parameter: $status");
                  //                                                             if (status == "success") {
                  //                                                               print("Purchase successful.");
                  //                                                               // walletApiController.walletaddapi(wallet: walletController.text, uid: userdata['id'],context: context).then((value) {
                  //                                                               //   walletReportApiController.walletreportApi(uid: userdata['id']);
                  //                                                               // });
                  //                                                               return NavigationDecision.prevent;
                  //                                                             } else {
                  //                                                               print("Purchase failed with status: $status.");
                  //                                                               Navigator.pop(context);
                  //                                                               Fluttertoast.showToast(msg: status, timeInSecForIosWeb: 4);
                  //                                                               return NavigationDecision.prevent;
                  //                                                             }
                  //                                                           }
                  //                                                           return NavigationDecision.navigate;
                  //                                                         },
                  //                                                       ),
                  //                                                     ));
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   7) {
                  //                                                 print(
                  //                                                     "Payfast");
                  //                                                 Navigator.push(
                  //                                                     context,
                  //                                                     MaterialPageRoute(
                  //                                                       builder: (context) =>
                  //                                                           PaymentWebVIew(
                  //                                                         initialUrl: "${Config.imageurl}payment/payfast-payment?amount=100&uid=20&request_id=158",
                  //                                                         navigationDelegate: (request) async {
                  //                                                           final uri = Uri.parse(request.url);
                  //                                                           print("Navigating to URL: ${request.url}");
                  //                                                           print("Parsed URI: $uri");

                  //                                                           // Check the status parameter instead of Result
                  //                                                           final status = uri.queryParameters["status"];
                  //                                                           print("Hello Status:---- $status");

                  //                                                           if (status == null) {
                  //                                                             print("No status parameter found.");
                  //                                                           } else {
                  //                                                             print("Status parameter: $status");
                  //                                                             if (status == "success") {
                  //                                                               print("Purchase successful.");
                  //                                                               // walletApiController.walletaddapi(wallet: walletController.text, uid: userdata['id'],context: context).then((value) {
                  //                                                               //   walletReportApiController.walletreportApi(uid: userdata['id']);
                  //                                                               // });
                  //                                                               return NavigationDecision.prevent;
                  //                                                             } else {
                  //                                                               print("Purchase failed with status: $status.");
                  //                                                               Navigator.pop(context);
                  //                                                               Fluttertoast.showToast(msg: status, timeInSecForIosWeb: 4);
                  //                                                               return NavigationDecision.prevent;
                  //                                                             }
                  //                                                           }
                  //                                                           return NavigationDecision.navigate;
                  //                                                         },
                  //                                                       ),
                  //                                                     ));
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   8) {
                  //                                                 print(
                  //                                                     "Midtrans");
                  //                                                 Navigator.push(
                  //                                                     context,
                  //                                                     MaterialPageRoute(
                  //                                                       builder: (context) =>
                  //                                                           PaymentWebVIew(
                  //                                                         initialUrl: "${Config.imageurl}payment/midtrans-payment?amount=100&uid=20&request_id=158",
                  //                                                         navigationDelegate: (request) async {
                  //                                                           final uri = Uri.parse(request.url);
                  //                                                           print("Navigating to URL: ${request.url}");
                  //                                                           print("Parsed URI: $uri");

                  //                                                           // Check the status parameter instead of Result
                  //                                                           final status = uri.queryParameters["status"];
                  //                                                           print("Hello Status:---- $status");

                  //                                                           if (status == null) {
                  //                                                             print("No status parameter found.");
                  //                                                           } else {
                  //                                                             print("Status parameter: $status");
                  //                                                             if (status == "success") {
                  //                                                               print("Purchase successful.");
                  //                                                               // walletApiController.walletaddapi(wallet: walletController.text, uid: userdata['id'],context: context).then((value) {
                  //                                                               //   walletReportApiController.walletreportApi(uid: userdata['id']);
                  //                                                               // });
                  //                                                               return NavigationDecision.prevent;
                  //                                                             } else {
                  //                                                               print("Purchase failed with status: $status.");
                  //                                                               Navigator.pop(context);
                  //                                                               Fluttertoast.showToast(msg: status, timeInSecForIosWeb: 4);
                  //                                                               return NavigationDecision.prevent;
                  //                                                             }
                  //                                                           }
                  //                                                           return NavigationDecision.navigate;
                  //                                                         },
                  //                                                       ),
                  //                                                     ));
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   9) {
                  //                                                 print(
                  //                                                     "Cash");
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![
                  //                                                           payment]
                  //                                                       .id ==
                  //                                                   10) {
                  //                                                 print(
                  //                                                     "Pay with QR Code");
                  //                                               } else if (paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![payment]
                  //                                                       .id ==
                  //                                                   11) {
                  //                                                 print(
                  //                                                     "Bank Account");
                  //                                               } else {
                  //                                                 // Get.back();
                  //                                                 print(
                  //                                                     "+++++++++++else+++++++++++");
                  //                                                 ScaffoldMessenger.of(
                  //                                                         context)
                  //                                                     .showSnackBar(
                  //                                                   SnackBar(
                  //                                                       content:
                  //                                                           Text('Not Valid'.tr),
                  //                                                       behavior: SnackBarBehavior.floating,
                  //                                                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  //                                                 );
                  //                                               }
                  //                                             },
                  //                                   child: paymentGetApiController
                  //                                               .paymentgetwayapi!
                  //                                               .paymentList![
                  //                                                   index]
                  //                                               .status ==
                  //                                           "0"
                  //                                       ? const SizedBox()
                  //                                       : Container(
                  //                                           height: 90,
                  //                                           margin:
                  //                                               const EdgeInsets
                  //                                                   .only(
                  //                                                   left:
                  //                                                       10,
                  //                                                   right:
                  //                                                       10,
                  //                                                   top: 6,
                  //                                                   bottom:
                  //                                                       6),
                  //                                           padding:
                  //                                               const EdgeInsets
                  //                                                   .all(5),
                  //                                           decoration:
                  //                                               BoxDecoration(
                  //                                             // color: Colors.yellowAccent,
                  //                                             border: Border.all(
                  //                                                 color: payment ==
                  //                                                         index
                  //                                                     ? theamcolore
                  //                                                     : Colors
                  //                                                         .grey
                  //                                                         .withOpacity(0.4)),
                  //                                             borderRadius:
                  //                                                 BorderRadius
                  //                                                     .circular(
                  //                                                         15),
                  //                                           ),
                  //                                           child: Center(
                  //                                             child:
                  //                                                 ListTile(
                  //                                               leading:
                  //                                                   Transform
                  //                                                       .translate(
                  //                                                 offset:
                  //                                                     const Offset(
                  //                                                         -5,
                  //                                                         0),
                  //                                                 child:
                  //                                                     Container(
                  //                                                   height:
                  //                                                       100,
                  //                                                   width:
                  //                                                       60,
                  //                                                   decoration: BoxDecoration(
                  //                                                       borderRadius:
                  //                                                           BorderRadius.circular(15),
                  //                                                       border: Border.all(color: Colors.grey.withOpacity(0.4)),
                  //                                                       image: DecorationImage(image: NetworkImage('${Config.imageurl}${paymentGetApiController.paymentgetwayapi!.paymentList![index].image}'))),
                  //                                                 ),
                  //                                               ),
                  //                                               title:
                  //                                                   Padding(
                  //                                                 padding: EdgeInsets.only(
                  //                                                     bottom:
                  //                                                         4),
                  //                                                 child:
                  //                                                     Text(
                  //                                                   paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![index]
                  //                                                       .name
                  //                                                       .toString(),
                  //                                                   style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                                                       fontSize:
                  //                                                           16,
                  //                                                       fontWeight:
                  //                                                           FontWeight.bold,
                  //                                                       color: notifier.textColor),
                  //                                                   maxLines:
                  //                                                       2,
                  //                                                 ),
                  //                                               ),
                  //                                               subtitle:
                  //                                                   Padding(
                  //                                                 padding: const EdgeInsets
                  //                                                     .only(
                  //                                                     bottom:
                  //                                                         4),
                  //                                                 child:
                  //                                                     Text(
                  //                                                   paymentGetApiController
                  //                                                       .paymentgetwayapi!
                  //                                                       .paymentList![index]
                  //                                                       .subTitle
                  //                                                       .toString(),
                  //                                                   style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                                                       fontSize:
                  //                                                           12,
                  //                                                       fontWeight:
                  //                                                           FontWeight.bold,
                  //                                                       color: notifier.textColor),
                  //                                                   maxLines:
                  //                                                       2,
                  //                                                 ),
                  //                                               ),
                  //                                               trailing:
                  //                                                   Radio(
                  //                                                 value: payment ==
                  //                                                         index
                  //                                                     ? true
                  //                                                     : false,
                  //                                                 fillColor:
                  //                                                     MaterialStatePropertyAll(
                  //                                                         theamcolore),
                  //                                                 groupValue:
                  //                                                     true,
                  //                                                 onChanged:
                  //                                                     (value) {
                  //                                                   print(
                  //                                                       value);
                  //                                                   setState(
                  //                                                       () {
                  //                                                     selectedOption =
                  //                                                         value.toString();
                  //                                                     selectBoring = paymentGetApiController
                  //                                                         .paymentgetwayapi!
                  //                                                         .paymentList![index]
                  //                                                         .image!;
                  //                                                   });
                  //                                                 },
                  //                                               ),
                  //                                             ),
                  //                                           ),
                  //                                         ),
                  //                                 );
                  //                               }),
                  //                         ),
                  //                       ],
                  //                     ),
                  //                   ),
                  //                 ),
                  //               );
                  //             },
                  //           ),
                  //         );
                  //       },
                  //       child: Container(
                  //         width: 130,
                  //         padding: const EdgeInsets.all(8),
                  //         decoration: BoxDecoration(
                  //           color: theamcolore,
                  //           borderRadius: BorderRadius.circular(30),
                  //         ),
                  //         child: Row(
                  //           children: [
                  //             Container(
                  //               height: 40,
                  //               width: 40,
                  //               decoration: const BoxDecoration(
                  //                 color: Colors.white,
                  //                 shape: BoxShape.circle,
                  //               ),
                  //               child: const Center(
                  //                 child: Image(
                  //                   image:
                  //                       AssetImage("assets/arrow-up.png"),
                  //                   height: 18,
                  //                   width: 18,
                  //                 ),
                  //               ),
                  //             ),
                  //             const SizedBox(
                  //               width: 10,
                  //             ),
                  //             Text("Top-up".tr,
                  //                 style: Theme.of(context)
                  //                     .textTheme
                  //                     .bodyMedium!
                  //                     .copyWith(color: Colors.white)),
                  //           ],
                  //         ),
                  //       ),
                  //     ),
                  //   ],
                  // ),
                  const SizedBox(
                    height: 20,
                  ),

                  // InkWell(
                  //   onTap: () {
                  //     Share.share(
                  //       "You can download ${appName} and it just takes a few moments to get started. Your support would mean a lot to us and to the causes we’re working towards:${Platform.isAndroid ? 'https://play.google.com/store/apps/details?id=${packageName}' : Platform.isIOS ? 'https://apps.apple.com/us/app/${appName}/id${packageName}' : ""}",
                  //     );
                  //   },
                  //   child: Image.asset(
                  //     "assets/images/refer_image.png",
                  //     fit: BoxFit.cover,
                  //   ),
                  // ),

                  // InkWell(
                  //   onTap: () {
                  //     Share.share(
                  //       "You can download ${appName} and it just takes a few moments to get started. Your support would mean a lot to us and to the causes we’re working towards:${Platform.isAndroid ? 'https://play.google.com/store/apps/details?id=${packageName}' : Platform.isIOS ? 'https://apps.apple.com/us/app/${appName}/id${packageName}' : ""}",
                  //     );
                  //   },
                  //   child: Container(
                  //     width: MediaQuery.of(context).size.width,
                  //     decoration: BoxDecoration(
                  //         color: theamcolore,
                  //         borderRadius: BorderRadius.circular(10)),
                  //     child: Padding(
                  //       padding: const EdgeInsets.all(15),
                  //       child: Column(
                  //         crossAxisAlignment: CrossAxisAlignment.start,
                  //         mainAxisAlignment: MainAxisAlignment.center,
                  //         children: [
                  //           Row(
                  //             crossAxisAlignment: CrossAxisAlignment.center,
                  //             mainAxisAlignment: MainAxisAlignment.center,
                  //             children: [
                  //               Column(
                  //                 crossAxisAlignment:
                  //                     CrossAxisAlignment.start,
                  //                 mainAxisAlignment:
                  //                     MainAxisAlignment.center,
                  //                 mainAxisSize: MainAxisSize.min,
                  //                 children: [
                  //                   Text(
                  //                     "Invite a friend, and".tr,
                  //                     style: Theme.of(context)
                  //                         .textTheme
                  //                         .bodyMedium!
                  //                         .copyWith(
                  //                             color: Colors.white,
                  //                             fontSize: 14,
                  //                             fontWeight: FontWeight.bold),
                  //                     maxLines: 2,
                  //                   ),
                  //                   const SizedBox(
                  //                     height: 5,
                  //                   ),
                  //                   Text(
                  //                     "start the adventure ".tr,
                  //                     style: Theme.of(context)
                  //                         .textTheme
                  //                         .bodyMedium!
                  //                         .copyWith(
                  //                             color: Colors.white,
                  //                             fontSize: 14,
                  //                             fontWeight: FontWeight.bold),
                  //                     maxLines: 2,
                  //                   ),
                  //                   const SizedBox(
                  //                     height: 5,
                  //                   ),
                  //                   Text("together with our ".tr,
                  //                       style: Theme.of(context)
                  //                           .textTheme
                  //                           .bodyMedium!
                  //                           .copyWith(
                  //                               color: Colors.white,
                  //                               fontSize: 14,
                  //                               fontWeight:
                  //                                   FontWeight.bold)),
                  //                   const SizedBox(
                  //                     height: 5,
                  //                   ),
                  //                   Text("app today!".tr,
                  //                       style: Theme.of(context)
                  //                           .textTheme
                  //                           .bodyMedium!
                  //                           .copyWith(
                  //                               color: Colors.white,
                  //                               fontSize: 14,
                  //                               fontWeight:
                  //                                   FontWeight.bold)),
                  //                   const SizedBox(
                  //                     height: 15,
                  //                   ),
                  //                   Row(
                  //                     children: [
                  //                       Text("Invite friend".tr,
                  //                           style: Theme.of(context)
                  //                               .textTheme
                  //                               .bodyMedium!
                  //                               .copyWith(
                  //                                   color: Colors.yellow,
                  //                                   fontSize: 14)),
                  //                       const SizedBox(
                  //                         width: 5,
                  //                       ),
                  //                       const Icon(
                  //                           Icons.arrow_right_alt_sharp,
                  //                           color: Colors.yellow),
                  //                     ],
                  //                   ),
                  //                 ],
                  //               ),
                  //               const Spacer(),
                  //               Lottie.asset('assets/lottie/wallet2.json',
                  //                   height: 120),
                  //             ],
                  //           )
                  //         ],
                  //       ),
                  //     ),
                  //   ),
                  // ),
                  Builder(builder: (context) {
                    final hasTransactions = (walletReportApiController
                            .walletReportApiModel?.walletData?.isNotEmpty) ==
                        true;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Recent Transactions'.tr,
                              style: const TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111827),
                              ),
                            ),
                            GestureDetector(
                              onTap: hasTransactions
                                  ? () => _showAllTransactions(
                                      context, walletReportApiController)
                                  : null,
                              child: Text(
                                'View All'.tr,
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: hasTransactions
                                      ? theamcolor
                                      : Colors.grey.shade400,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildTransactionList(walletReportApiController),
                      ],
                    );
                  }),

                  const SizedBox(
                    height: 15,
                  ),
                  // Padding(
                  //   padding: const EdgeInsets.only(left: 0, right: 0),
                  //   child: Column(
                  //     children: [
                  //       walletReportApiController
                  //               .walletReportApiModel!.walletData!.isEmpty
                  //           ? const SizedBox()
                  //           : Row(
                  //               children: [
                  //                 Text(
                  //                   'Transaction History'.tr,
                  //                   style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                       fontSize: 17,
                  //                       fontWeight: FontWeight.bold,
                  //                       color: notifier.textColor),
                  //                 ),
                  //                 const Spacer(),
                  //               ],
                  //             ),
                  //     ],
                  //   ),
                  // ),
                  const SizedBox(
                    height: 7,
                  ),
                  // Expanded(
                  //   child: ListView.separated(
                  //       separatorBuilder: (context, index) {
                  //         return const SizedBox(
                  //           width: 0,
                  //         );
                  //       },
                  //       shrinkWrap: true,
                  //       physics: const BouncingScrollPhysics(),
                  //       scrollDirection: Axis.vertical,
                  //       itemCount: walletReportApiController
                  //           .walletReportApiModel!.walletData!.length,
                  //       itemBuilder: (BuildContext context, int index) {
                  //         return ListTile(
                  //           contentPadding: EdgeInsets.zero,
                  //           leading: walletReportApiController
                  //                       .walletReportApiModel!
                  //                       .walletData![index]
                  //                       .status ==
                  //                   '2'
                  //               ? const Image(
                  //                   image: AssetImage('assets/Debit.png'),
                  //                   height: 40)
                  //               : const Image(
                  //                   image: AssetImage('assets/Creadit.png'),
                  //                   height: 40),
                  //           title: Transform.translate(
                  //               offset: Offset(-6, 0),
                  //               child: Text(
                  //                   walletReportApiController
                  //                       .walletReportApiModel!
                  //                       .walletData![index]
                  //                       .pname
                  //                       .toString(),
                  //                   style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                       fontWeight: FontWeight.bold,
                  //                       fontSize: 15,
                  //                       color: notifier.textColor))),
                  //           subtitle: Column(
                  //             crossAxisAlignment: CrossAxisAlignment.start,
                  //             children: [
                  //               Transform.translate(
                  //                   offset: const Offset(-6, 0),
                  //                   child: walletReportApiController
                  //                               .walletReportApiModel!
                  //                               .walletData![index]
                  //                               .status ==
                  //                           '2'
                  //                       ? Text("Debit".tr,
                  //                           style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                               fontSize: 15,
                  //                               color: Colors.grey))
                  //                       : Text("Credit".tr,
                  //                           style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                               fontSize: 15,
                  //                               color: Colors.grey))),
                  //               const SizedBox(
                  //                 height: 3,
                  //               ),
                  //               walletReportApiController
                  //                           .walletReportApiModel!
                  //                           .walletData![index]
                  //                           .status ==
                  //                       '2'
                  //                   ? Transform.translate(
                  //                       offset: const Offset(-6, 0),
                  //                       child: Text(
                  //                           "Ride Id: ${walletReportApiController.walletReportApiModel!.walletData![index].type}"
                  //                               .tr,
                  //                           style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                               fontSize: 15,
                  //                               color: Colors.grey)))
                  //                   : const SizedBox(),
                  //             ],
                  //           ),
                  //           trailing: Column(
                  //             crossAxisAlignment: CrossAxisAlignment.end,
                  //             mainAxisAlignment: MainAxisAlignment.center,
                  //             children: [
                  //               // SizedBox(height: 3,),
                  //               Text(
                  //                 "${walletReportApiController.walletReportApiModel!.walletData![index].date}",
                  //                 style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                     color: notifier.textColor),
                  //               ),
                  //               const SizedBox(
                  //                 height: 3,
                  //               ),
                  //               Text(
                  //                   '${walletReportApiController.walletReportApiModel!.walletData![index].status == '2' ? '-' : "+"} $currencyy${walletReportApiController.walletReportApiModel!.walletData![index].amount}',
                  //                   style: TextStyle(
                  // fontFamily: AppFonts.fontFamily,
                  //                       fontSize: 15,
                  //                       fontWeight: FontWeight.bold,
                  //                       color: walletReportApiController
                  //                                   .walletReportApiModel!
                  //                                   .walletData![index]
                  //                                   .status ==
                  //                               "2"
                  //                           ? Colors.red
                  //                           : Colors.green)),
                  //             ],
                  //           ),
                  //         );
                  //       }),
                  // ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class BalanceCard extends StatelessWidget {
  final double totalBalance;
  final VoidCallback onTopUpPressed;

  const BalanceCard({
    super.key,
    required this.totalBalance,
    required this.onTopUpPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      // decoration: BoxDecoration(
      //   borderRadius: BorderRadius.circular(15), // Rounded corners
      //   gradient: const LinearGradient(
      //     colors: [
      //       Color(0xFF193599),
      //       Color(0xFF94A6E6),
      //     ],
      //     begin: Alignment.topLeft,
      //     end: Alignment.bottomRight,
      //   ),
      //   boxShadow: [
      //     BoxShadow(
      //       color: Colors.black.withOpacity(0.2),
      //       spreadRadius: 2,
      //       blurRadius: 7,
      //       offset: const Offset(0, 3), // changes position of shadow
      //     ),
      //   ],
      // ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Total Balance',
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: theamcolor,
                  fontSize: 18,
                  fontWeight: FontWeight.normal,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '₹${totalBalance.toInt()}',
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  // color: Colors.white,
                  color: theamcolor,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(
            width: 100,
            height: 45,
            child: ElevatedButton(
              onPressed: onTopUpPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: theamcolor,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: EdgeInsets.zero,
                elevation: 0,
              ),
              child: Text(
                'Top-up',
                style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600, // Semi-bold
                    color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TransactionCard extends StatelessWidget {
  final String transactionType;
  final String status;
  final String date;
  final String time;
  final double amount;
  final bool isCredit; // true for credit, false for debit

  const TransactionCard({
    Key? key,
    required this.transactionType,
    required this.status,
    required this.date,
    required this.time,
    required this.amount,
    this.isCredit = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0, // No shadow for the card
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
      ),
      color: Color(0xFFF9F9F9),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              "assets/images/money-bag-02.png",
              height: 24,
            ),
            SizedBox(width: 8.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transactionType,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 4.0),
                  Text(
                    status,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$date, $time',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4.0),
                Text(
                  '${isCredit ? '+' : '-'} ₹${amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isCredit ? Colors.green[700] : Colors.red[700],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class WalletPaymentBottomSheet extends StatefulWidget {
  final RazorPayClass razorPayClass;
  final PaymentGetApiController paymentGetApiController;
  final dynamic decodeUid;
  final void Function(int id) onPaymentIdSelected;
  final WalletBanner? preselectedBanner;

  const WalletPaymentBottomSheet({
    Key? key,
    required this.razorPayClass,
    required this.paymentGetApiController,
    required this.decodeUid,
    required this.onPaymentIdSelected,
    this.preselectedBanner,
  }) : super(key: key);

  @override
  State<WalletPaymentBottomSheet> createState() =>
      _WalletPaymentBottomSheetState();
}

class _WalletPaymentBottomSheetState extends State<WalletPaymentBottomSheet> {
  final TextEditingController _amountController = TextEditingController();
  final FocusNode _amountFocus = FocusNode();
  String _amountText = '';

  // Active banner offer (null = no offer)
  WalletBanner? _activeBanner;

  static const List<int> _quickAmounts = [100, 200, 500, 1000];

  @override
  void initState() {
    super.initState();
    _activeBanner = widget.preselectedBanner;
    // Pre-fill amount if banner has a defined recharge amount
    if (_activeBanner?.rechargeAmount != null) {
      _amountController.text =
          _activeBanner!.rechargeAmount!.toStringAsFixed(0);
    }
    _amountController.addListener(() {
      setState(() {
        _amountText = _amountController.text;
        // Clear active banner if user manually changes the amount away from it
        if (_activeBanner != null &&
            _amountText.trim() !=
                _activeBanner!.rechargeAmount!.toStringAsFixed(0)) {
          _activeBanner = null;
        }
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_amountFocus);
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      Fluttertoast.showToast(msg: 'Please enter an amount');
      return;
    }
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      Fluttertoast.showToast(msg: 'Please enter a valid amount');
      return;
    }

    final paymentList =
        widget.paymentGetApiController.paymentgetwayapi?.paymentList;
    final razorpayEntry = paymentList?.firstWhere(
      (p) => p.id == 1,
      orElse: () => paymentList.first,
    );

    if (razorpayEntry == null) {
      Fluttertoast.showToast(msg: 'Payment gateway not available');
      return;
    }

    final rawAttribute = razorpayEntry.attribute ?? '';
    if (rawAttribute.isEmpty) {
      Fluttertoast.showToast(msg: 'Razorpay key not configured');
      return;
    }
    // attribute is stored as "key,secret,webhooksecret" — extract only the key
    final key = rawAttribute.contains(',')
        ? rawAttribute.split(',').first.trim()
        : rawAttribute.trim();
    if (key.isEmpty) {
      Fluttertoast.showToast(msg: 'Razorpay key not configured');
      return;
    }

    // Sync amount + bonus to globals so handlePaymentSuccess reads the right values
    walletController.text = amountText;
    walletBonusAmount = _activeBanner?.bonusAmount ?? 0;

    widget.onPaymentIdSelected(razorpayEntry.id ?? 1);

    // Capture values before closing the sheet — context will be gone after pop
    final capturedKey = key;
    final capturedAmount = amountText;
    final capturedNumber = '${widget.decodeUid?['phone'] ?? ''}';
    final capturedName = '${widget.decodeUid?['email'] ?? 'Wallet Top Up'}';
    final capturedRazorPay = widget.razorPayClass;
    final capturedUid = '${widget.decodeUid?['id'] ?? ''}';

    Navigator.of(context).pop();

    // Mint a Razorpay order so we can pass both order_id and customer_id
    // to checkout — required by RBI tokenization rules on live keys
    // whenever customer_id is present. Best-effort: if this fails we
    // fall back to anonymous order-less checkout (no saved card UX).
    String? orderId;
    String? customerId;
    String? orderKey;
    if (capturedUid.isNotEmpty) {
      try {
        final r = await http
            .post(
              Uri.parse('${Config.baseurl}create_razorpay_order_simple'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'uid': capturedUid,
                'amount': double.tryParse(capturedAmount) ?? 0,
                'purpose': 'wallet_topup',
              }),
            )
            .timeout(const Duration(seconds: 8));
        if (r.statusCode == 200) {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          final o = '${body['razorpay_order_id'] ?? ''}'.trim();
          final c = '${body['razorpay_customer_id'] ?? ''}'.trim();
          final k = '${body['razorpay_key_id'] ?? ''}'.trim();
          if (o.isNotEmpty) orderId = o;
          if (c.isNotEmpty) customerId = c;
          if (k.isNotEmpty) orderKey = k;
        }
      } catch (_) {}
    }

    // Wait for the bottom sheet dismiss animation to fully complete before
    // launching Razorpay — opening it mid-animation causes it to silently fail
    Future.delayed(const Duration(milliseconds: 400), () {
      capturedRazorPay.openCheckout(
        key: orderKey ?? capturedKey,
        amount: capturedAmount,
        number: capturedNumber,
        razorOrderId: orderId ?? '',
        name: capturedName,
        customerId: customerId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool hasAmount = _amountText.trim().isNotEmpty &&
        (double.tryParse(_amountText.trim()) ?? 0) > 0;
    final String cur = currencybol.isEmpty ? '₹' : currencybol;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFAFBFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            // Title
            Text(
              'Add Money to Wallet',
              style: const TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Enter amount to top up via Razorpay',
              style: const TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 13,
                color: Color(0xFF9CA3AF),
              ),
            ),
            // Offer chip — shown when a promo banner is active
            if (_activeBanner != null && _activeBanner!.hasOffer) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B35), Color(0xFFFF9F1C)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_offer_rounded,
                        color: Colors.white, size: 15),
                    const SizedBox(width: 6),
                    Text(
                      'Pay ${currencybol.isEmpty ? '₹' : currencybol}${_activeBanner!.rechargeAmount!.toStringAsFixed(0)} → Get ${currencybol.isEmpty ? '₹' : currencybol}${_activeBanner!.totalCredit.toStringAsFixed(0)} in wallet  (+${currencybol.isEmpty ? '₹' : currencybol}${_activeBanner!.bonusAmount!.toStringAsFixed(0)} bonus)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),

            // Amount input
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FA),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasAmount ? theamcolor : Colors.grey.shade200,
                  width: hasAmount ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: hasAmount
                          ? theamcolor.withOpacity(0.08)
                          : Colors.grey.shade100,
                      borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(13)),
                    ),
                    child: Text(
                      cur,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: hasAmount ? theamcolor : Colors.grey[500],
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _amountController,
                      focusNode: _amountFocus,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: false),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w400,
                          color: Colors.grey[400],
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 14),
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_amountText.isNotEmpty)
                    GestureDetector(
                      onTap: () => _amountController.clear(),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Icon(Icons.cancel,
                            color: Colors.grey[400], size: 20),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Quick-select chips
            Row(
              children: List.generate(_quickAmounts.length, (i) {
                final amt = _quickAmounts[i];
                final isSelected = _amountController.text.trim() == '$amt';
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _amountController.text = '$amt';
                      _amountController.selection = TextSelection.fromPosition(
                        TextPosition(offset: _amountController.text.length),
                      );
                    },
                    child: Container(
                      margin: EdgeInsets.only(
                          right: i < _quickAmounts.length - 1 ? 8 : 0),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? theamcolor : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? theamcolor : Colors.grey.shade200,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '+$amt',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),

            // Razorpay payment method card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCDD8FF)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.payment_rounded,
                      size: 26,
                      color: Color(0xFF3064F0),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Razorpay',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          'UPI · Card · Net Banking · Wallet',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded,
                            color: Colors.green.shade600, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'Selected',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Continue / Pay button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: hasAmount ? _onContinue : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theamcolor,
                  disabledBackgroundColor: Colors.grey.shade200,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  hasAmount
                      ? (_activeBanner != null && _activeBanner!.hasOffer
                          ? 'Pay $cur${_amountText.trim()} · Get $cur${_activeBanner!.totalCredit.toStringAsFixed(0)}'
                          : 'Pay $cur${_amountText.trim()}')
                      : 'Enter Amount to Continue',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: hasAmount ? Colors.white : Colors.grey[400],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget walletBalanceHeader(double balance, VoidCallback onAdd) {
  final cur = currencybol.isEmpty ? "₹" : currencybol;
  return Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: const Color(0xFF1C1C2E),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1C1C2E).withOpacity(0.18),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          // Soft golden glow blob
          Positioned(
            right: -20,
            top: -20,
            child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theamcolor.withOpacity(0.12),
            ),
          ),
        ),
        Positioned(
          right: 30,
          bottom: -30,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theamcolor.withOpacity(0.07),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: theamcolor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.account_balance_wallet_rounded,
                        color: theamcolor, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Wallet Balance",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      color: Colors.white54,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                "$cur${balance.toStringAsFixed(2)}",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: onAdd,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                  decoration: BoxDecoration(
                    color: theamcolor,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: theamcolor.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        const Icon(Icons.add_rounded,
                          size: 18, color: Colors.black87),
                      const SizedBox(width: 6),
                      Text(
                        "Add Money",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      ),
    ),
  );
}

class _ReferEarnCard extends StatefulWidget {
  final String referralCode;
  final String referCredit;
  final String currency;
  final void Function(Rect shareOrigin) onShare;

  const _ReferEarnCard({
    required this.referralCode,
    required this.referCredit,
    required this.currency,
    required this.onShare,
  });

  @override
  State<_ReferEarnCard> createState() => _ReferEarnCardState();
}

class _ReferEarnCardState extends State<_ReferEarnCard> {
  bool _isSharing = false;

  @override
  Widget build(BuildContext context) {
    final hasCode = widget.referralCode.isNotEmpty;
    final displayCode = hasCode ? widget.referralCode : '---';
    final rewardText = widget.referCredit.isNotEmpty
        ? "${widget.currency}${widget.referCredit}"
        : "";

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F3F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top image banner with rounded corners
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Image.asset(
              'assets/lottie/refer.gif',
              height: 180,
              width: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                height: 180,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theamcolor.withOpacity(0.15),
                      theamcolor.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(Icons.card_giftcard_rounded,
                    size: 64, color: theamcolor),
              ),
            ),
          ),

          // Content area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Title
                const Text(
                  'Refer & Earn',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 24,
                    fontFamily: AppFonts.fontFamily,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 6),

                // Subtitle
                Text(
                  rewardText.isNotEmpty
                      ? 'Invite friends and get $rewardText for each referral.'
                      : 'Invite friends and earn rewards for each referral.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 14,
                    fontFamily: AppFonts.fontFamily,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),

                // Code pill + share button
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      // Code block
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'YOUR CODE',
                              style: TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 10,
                                fontFamily: AppFonts.fontFamily,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              displayCode,
                              style: TextStyle(
                                color: hasCode
                                    ? const Color(0xFF111827)
                                    : Colors.grey[400],
                                fontSize: 18,
                                fontFamily: AppFonts.fontFamily,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Share button
                      Builder(
                        builder: (btnCtx) => GestureDetector(
                          onTap: (hasCode && !_isSharing)
                              ? () async {
                                  final box =
                                      btnCtx.findRenderObject() as RenderBox?;
                                  final origin = box == null
                                      ? Rect.zero
                                      : box.localToGlobal(Offset.zero) &
                                          box.size;
                                  setState(() => _isSharing = true);
                                  try {
                                    widget.onShare(origin);
                                  } finally {
                                    await Future.delayed(
                                        const Duration(milliseconds: 800));
                                    if (mounted) {
                                      setState(() => _isSharing = false);
                                    }
                                  }
                                }
                              : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: theamcolor,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: theamcolor.withOpacity(0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: _isSharing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black87,
                                    ),
                                  )
                                : const Text(
                                    'Share',
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                      fontFamily: AppFonts.fontFamily,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget referEarnCard({
  required String referralCode,
  required String referCredit,
  required String currency,
  required void Function(Rect shareOrigin) onShare,
}) {
  return _ReferEarnCard(
    referralCode: referralCode,
    referCredit: referCredit,
    currency: currency,
    onShare: onShare,
  );
}

Widget walletTransactionTile({
  required String title,
  required String subtitle,
  required String time,
  required double amount,
  required bool isCredit,
}) {
  final Color accentColor =
      isCredit ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
  final Color bgColor =
      isCredit ? const Color(0xFFF0FDF4) : const Color(0xFFFFF1F2);

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFF1F3F5)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(
            isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            color: accentColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: const Color(0xFF111827),
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 12,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
              if (time.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  time,
                  style: const TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 11,
                    color: Color(0xFFB0B8C5),
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          "${isCredit ? '+' : '-'}$currencybol${amount.toStringAsFixed(2)}",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: accentColor,
          ),
        ),
      ],
    ),
  );
}

// ─── Wallet Banner Carousel ───────────────────────────────────────────────────

class WalletBannerCarousel extends StatefulWidget {
  final List<WalletBanner> banners;
  final String currency;
  final void Function(WalletBanner banner) onBannerTap;

  const WalletBannerCarousel({
    Key? key,
    required this.banners,
    required this.currency,
    required this.onBannerTap,
  }) : super(key: key);

  @override
  State<WalletBannerCarousel> createState() => _WalletBannerCarouselState();
}

class _WalletBannerCarouselState extends State<WalletBannerCarousel> {
  final PageController _pageController = PageController(viewportFraction: 0.92);
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    // Auto-scroll every 3 seconds
    Future.delayed(const Duration(seconds: 3), _autoScroll);
  }

  void _autoScroll() {
    if (!mounted) return;
    final next = (_currentPage + 1) % widget.banners.length;
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
    Future.delayed(const Duration(seconds: 3), _autoScroll);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Special Offers',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ),
        SizedBox(
          height: 80,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.banners.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, i) {
              final banner = widget.banners[i];
              return GestureDetector(
                onTap: () => widget.onBannerTap(banner),
                child: Container(
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: const Color(0xFF1C1C2E),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Banner image
                        if (banner.imageUrl != null &&
                            banner.imageUrl!.isNotEmpty)
                          Image.network(
                            banner.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _defaultBannerBg(banner),
                          )
                        else
                          _defaultBannerBg(banner),
                        // Gradient overlay
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withOpacity(0.6),
                                Colors.black.withOpacity(0.1),
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                        ),
                        // Text content
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (banner.hasOffer) ...[
                                      RichText(
                                        text: TextSpan(children: [
                                          TextSpan(
                                            text:
                                                'Pay ${widget.currency}${banner.rechargeAmount!.toStringAsFixed(0)}  ',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          TextSpan(
                                            text:
                                                'Get ${widget.currency}${banner.totalCredit.toStringAsFixed(0)}',
                                            style: const TextStyle(
                                              color: Color(0xFFFFD700),
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ]),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '+${widget.currency}${banner.bonusAmount!.toStringAsFixed(0)} FREE bonus',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.65),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ] else ...[
                                      Text(
                                        banner.title ?? 'Wallet Offer',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (banner.subtitle != null)
                                        Text(
                                          banner.subtitle!,
                                          style: TextStyle(
                                            color:
                                                Colors.white.withOpacity(0.65),
                                            fontSize: 12,
                                          ),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: theamcolor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Recharge',
                                  style: TextStyle(
                                    color: Colors.black87,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Dots indicator
        if (widget.banners.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.banners.length, (i) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _currentPage ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _currentPage ? theamcolor : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _defaultBannerBg(WalletBanner banner) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [theamcolor.withOpacity(0.9), theamcolor.withOpacity(0.5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
