// ignore_for_file: avoid_print, unused_field, unused_element, depend_on_referenced_packages
// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables
// ignore_for_file: avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps
// ignore_for_file: prefer_final_fields, unused_import, must_be_immutable, use_super_parameters
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings
// ignore_for_file: unnecessary_string_interpolations, await_only_futures, prefer_const_constructors
// ignore_for_file: avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/my_ride_detail_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'package:poolpal/api_code/home_wallet_api_controller.dart';
import 'package:poolpal/api_code/ride_details_controller.dart';
import 'package:poolpal/api_code/vihical_ride_complete_order_api_controller.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/app_bar_back_button.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/api_code/coupon_payment_api_contoller.dart';
import 'package:poolpal/api_code/review_data_api_controller.dart';
import 'package:poolpal/common_code/common_flow_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/payment_screen/razorpay.dart';
import 'map_screen.dart';

class RideCompletePaymentScreen extends StatefulWidget {
  final String bookingType;
  final String? orderId;
  final String requestId;

  /// Whether the payment screen is currently open (any instance).
  static bool isOpen = false;

  const RideCompletePaymentScreen({
    super.key,
    required this.bookingType,
    this.orderId,
    required this.requestId,
  });

  @override
  State<RideCompletePaymentScreen> createState() =>
      _RideCompletePaymentScreenState();
}

class _RideCompletePaymentScreenState extends State<RideCompletePaymentScreen> {
  // Constants
  static const double _containerRadius = 8.0;
  static const double _expansionTileIconSize = 23.0;
  static const double _walletImageSize = 30.0;
  static const double _paymentItemHeight = 90.0;
  static const double _paymentItemImageSize = 60.0;

  // State variables
  late IO.Socket _socket;
  dynamic _decodeUid;
  String? _currency;
  String? _userId;

  double _walletAmount = 0.00;
  double _walletAmountCondition = 0.00;
  double _finalTotalSeconds = 0.00;

  bool _switchValue = false;
  int _paymentId = 0;
  int _paymentIndex = 0;
  double _walletValue = 0;
  double _walletMain = 0;

  File? _selectedImage;
  File? _selectedImage1;

  bool _cashPopupShown = false;

  /// Tracks whether the current payment was initiated via the active-ride flow
  /// (create_razorpay_order_active_ride) so the success handler knows to call
  /// verify_payment_active_ride instead of complete_online_payment.
  bool _isActiveRidePayment = false;

  // Controllers
  final PaymentGetApiController _paymentGetApiController =
      Get.put(PaymentGetApiController());
  final OrderDetailsController _orderDetailsController =
      Get.put(OrderDetailsController());
  final VihicalRideCompleteOrderApiController
      _vihicalRideCompleteOrderApiController =
      Get.put(VihicalRideCompleteOrderApiController());
  final HomeWalletApiController _homeWalletApiController =
      Get.put(HomeWalletApiController());
  final RazorPayClass _razorPayClass = RazorPayClass();

  @override
  void initState() {
    super.initState();
    RideCompletePaymentScreen.isOpen = true;
    _initializeData();
  }

  Future<void> _initializeData() async {
    print('Request Id ${widget.requestId}');
    print('Order Id ${widget.orderId ?? ''}');
    await _loadUserData();
    final shouldContinue = await _initializeControllers();
    if (!shouldContinue) return;
    _setupSocketConnection();
    _setupRazorPayListeners();

    debugPrint("Initialization Completed ✔");
  }

  Future<void> _loadUserData() async {
    final preferences = await SharedPreferences.getInstance();
    final uid = preferences.getString("userLogin");
    final currency = preferences.getString("currenci");

    if (uid != null && currency != null) {
      _decodeUid = jsonDecode(uid);
      _currency = jsonDecode(currency);
      _userId = _decodeUid['id'].toString();

      // Fetch wallet balance from API
      await _homeWalletApiController.homwwalleteApi(
        uid: _userId!,
        context: context,
      );

      final walletStr =
          _homeWalletApiController.homeWalleteApiModel?.walletAmount ?? '0';
      _walletAmount = double.tryParse(walletStr) ?? 0.00;
      walleteamount = _walletAmount;

      setState(() {
        _walletAmountCondition = _walletAmount;
        _finalTotalSeconds = 0.0;
      });
    }
  }

  Future<bool> _initializeControllers() async {
    // Set initial payment ID safely
    _paymentId = int.tryParse(cashId.toString()) ?? 0;

    if (!mounted) return false;

    // Fetch order details
    final orderSuccess = await _orderDetailsController.fetchOrderDetails(
      uid: _userId.toString(),
      orderId: widget.requestId,
      type: widget.bookingType,
    );

    if (!orderSuccess || !mounted) return false;

    // Save finaltotal so wallet reset can restore it
    _finalTotalSeconds = finaltotal.toDouble();

    // If the ride is already completed/paid (status 8), redirect away instead of
    // showing the payment screen again (e.g. user tapped a stale notification).
    final rideStatus = _orderDetailsController.rideOrderDetails.value?.data?.status;
    if (rideStatus == '8') {
      debugPrint("ℹ️ Ride already completed (status=8). Redirecting to home.");
      RideCompletePaymentScreen.isOpen = false;
      Get.offAll(BottomNavBarScreen(selectvihical: false));
      return false;
    }

    // Fetch payment gateway list
    await _paymentGetApiController.paymentlistApi(context);

    if (!mounted) return false;

    _updatePaymentSelection();

    if (widget.orderId != null) {
      await _orderDetailsController.fetchRazorOrderIdDetails(
        uid: _userId.toString(),
        orderId: widget.orderId!,
      );
    }
    return true;
  }

  void _showCashPaymentPopupIfNeeded() {
    if (_cashPopupShown) return;

    final methodId =
        _orderDetailsController.rideOrderDetails.value?.data?.paymentMethod?.id;
    final isOnline = methodId == '1';
    final isPostpaid = methodId == '9';
    if (isOnline || isPostpaid || methodId == null) return;

    _cashPopupShown = true;

    final amount = _orderDetailsController
            .rideOrderDetails.value?.data?.paymentDetails?.finalPaidAmount ??
        0.0;
    final methodName = _orderDetailsController
            .rideOrderDetails.value?.data?.paymentMethod?.name ??
        'Cash';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theamcolor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.payments_outlined, size: 36, color: theamcolor),
              ),
              const SizedBox(height: 16),
              Text(
                "Pay with $methodName",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A1A1A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Please pay the driver".tr,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: Colors.grey.shade500,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
                  color: theamcolor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  "$_currency $amount",
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1A1A1A),
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theamcolor,
                    foregroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    "OK".tr,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A1A1A),
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _updatePaymentSelection() {
    final paymentList = _paymentGetApiController.paymentgetwayapi?.paymentList;
    final orderDetails = _orderDetailsController.rideOrderDetails.value;
    final razorOrderDetails =
        _orderDetailsController.razorPayOrderIdDetails.value;

    if (paymentList == null || paymentList.isEmpty) return;
    if (orderDetails?.data?.paymentMethod?.id == null) return;

    final orderMethodId = orderDetails!.data!.paymentMethod!.id.toString();

    for (int i = 0; i < paymentList.length; i++) {
      final item = paymentList[i];
      final itemId = item.id?.toString() ?? "";

      if (itemId == orderMethodId) {
        if (mounted) {
          setState(() {
            _paymentIndex = i;
            _paymentId = item.id ?? 0;
          });
        }

        // Check if this method is 'Pay Online'
        final name = (item.name ?? "").trim().toLowerCase();
        final isOnlinePayment = name == "pay online";

        // // Validate Razorpay details
        // final hasValidRazorOrder = razorOrderDetails != null &&
        //     (razorOrderDetails.razorpayOrderId?.isNotEmpty ?? false) &&
        //     (razorOrderDetails.razorpayKeyId?.isNotEmpty ?? false);

        // if (isOnlinePayment && hasValidRazorOrder) {
        //   _processPayment();
        // }

        break;
      }
    }
  }

  void _setupSocketConnection() {
    // Reuse the already-connected global socket (map_screen) instead of
    // creating a new connection — the global socket is already joined to
    // join_customer_room, so events arrive immediately.
    _socket = socket;

    _socket.on('Ride_Complete_Notify', (data) {
      debugPrint('Received Ride Complete Notification: $data');
      _handlePendingPaymentNotification(data);
    });

    listenParcelRideComplete();
  }

  void listenParcelRideComplete() {
    _socket.on('Parcel_Ride_Complete_Notify', (data) {
      debugPrint("📩 Received Parcel Ride Complete: $data");

      try {
        print('..............Going .............');
        _handlePendingPaymentNotification(data);
      } catch (e, s) {
        debugPrint("[socket] ❌ Error handling Parcel_Ride_Complete_Notify: $e");
        debugPrint(s.toString());
      }
    });
  }

  void _handlePendingPaymentNotification(dynamic data) async {
    if (data == null) {
      debugPrint("[socket] ⚠️ Received null data from socket.");
      return;
    }

    if (data is! Map) {
      debugPrint("⚠️ Invalid data format (expected Map). Received: $data");
      return;
    }

    // Set globals so rateBottomSheet() has the right IDs regardless of payment flow
    final reqId = data["request_id"]?.toString() ?? widget.requestId;
    final dId = data["d_id"]?.toString() ?? data["driver_id"]?.toString() ?? driver_id;
    if (reqId.isNotEmpty) ridecompleterequestid = reqId;
    if (dId.isNotEmpty) driver_id = dId;

    if (_orderDetailsController
            .rideOrderDetails.value?.data?.paymentMethod?.id ==
        '9') {
      pickupcontroller.text = "";
      dropcontroller.text = "";
      latitudepick = 0.00;
      longitudepick = 0.00;
      latitudedrop = 0.00;
      longitudedrop = 0.00;
      picktitle = "";
      picksubtitle = "";
      droptitle = "";
      dropsubtitle = "";
      droptitlelist = [];
      destinationlat = [];
      destinationlong = [];
      textfieldlist = [];
      Get.offAll(BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (ridecompleterequestid.isNotEmpty) rateBottomSheet();
      });
      return;
    }

    final payload = Map<String, dynamic>.from(data);

    final requestId = payload['request_id']?.toString() ?? '';
    final orderId = payload['order_id']?.toString() ?? '';
    final status = payload['status']?.toString() ?? '';

    debugPrint("📌 Notification Status: $status");
    debugPrint("📌 requestId from payload: $requestId");
    debugPrint("📌 Local widget.requestId: ${widget.requestId}");

    debugPrint("✅ Valid Notification for This Request:");
    debugPrint("📝 Full Payload: $payload");

    if (!mounted) return;

    // Ride has been completed by driver — switch to post-completion flow
    _isActiveRidePayment = false;

    // Re-fetch order details to get updated status & order_id
    await _orderDetailsController.fetchOrderDetails(
      uid: _userId.toString(),
      orderId: widget.requestId,
      type: widget.bookingType,
    );

    if (!mounted) return;
    setState(() {});

    // If backend created a Razorpay order (order_id exists), fetch its details
    if (orderId.isNotEmpty && orderId != '0' && orderId != 'null') {
      final done = await _orderDetailsController.fetchRazorOrderIdDetails(
        uid: _userId.toString(),
        orderId: orderId,
      );

      if (done) {
        debugPrint(
            "⚡ Razorpay Order ID fetched → Ready for post-completion payment");
      } else {
        debugPrint("❌ Failed to fetch Razorpay order details");
      }
    }
  }

  // Example Payload:
  // {
  //   status: "pending_payment",
  //   request_id,
  //   cart_id,
  //   order_id,
  //   booking_type,
  //   driver_name,
  //   total_amount,
  //   amount_to_pay,
  //   wallet_used,
  //   payment_method_id,
  //   payment_method,
  //   distance,
  //   duration,
  //   message
  // }

  void _setupRazorPayListeners() {
    _razorPayClass.initiateRazorPay(
      handlePaymentSuccess: _handlePaymentSuccess,
      handlePaymentError: _handlePaymentError,
      handleExternalWallet: _handleExternalWallet,
    );
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print('............... Entering  Payment Success .....................');

    _socket.emit('Payment_Status_Update', {
      'driver_':
          _orderDetailsController.rideOrderDetails.value?.data?.driver?.id ?? ''
    });

    print("Payment ID: ${response.paymentId}");
    print("Order ID: ${response.orderId}");
    print("Signature: ${response.signature}");

    if (_isActiveRidePayment) {
      // Active ride flow — verify payment via the new endpoint
      _verifyActiveRidePayment(
        razorpayPaymentId: response.paymentId ?? "",
        razorpayOrderId: response.orderId ?? "",
        razorpaySignature: response.signature ?? "",
      );
    } else {
      // Old flow — complete ride via complete_online_payment
      _completeRideAndShowRating(
          transaction_id: response.paymentId ?? "",
          razorpayOrderId: response.orderId ?? "",
          payment_method: "razor",
          razorpay_signature: response.signature ?? "");
    }
  }

  Future<void> _verifyActiveRidePayment({
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
  }) async {
    final verified = await _orderDetailsController.verifyPaymentForActiveRide(
      uid: _userId.toString(),
      requestId: widget.requestId,
      razorpayPaymentId: razorpayPaymentId,
      razorpayOrderId: razorpayOrderId,
      razorpaySignature: razorpaySignature,
    );

    if (verified) {
      showAppToast("Payment Completed Successfully".tr);
      _resetRideSelection();
      Get.offAll(BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (ridecompleterequestid.isNotEmpty) rateBottomSheet();
      });
    } else {
      showAppToast("Payment verification failed. Please contact support.".tr);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    _socket.emit('Online_Payment_Failed_Notify', {
      'driver_':
          _orderDetailsController.rideOrderDetails.value?.data?.driver?.id ?? ''
    });
    showAppToast('Payment Error: ${response.code} - ${response.message}',
        timeInSecForIosWeb: 4);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    showAppToast('External Wallet: ${response.walletName}',
        timeInSecForIosWeb: 4);
  }

  void _completeRideAndShowRating({
    String? transaction_id,
    String? razorpayOrderId,
    String? razorpay_signature,
    String? payment_method,
    // String? order,
  }) {
    final isTaxi =
        _orderDetailsController.rideOrderDetails.value?.data?.bookingType ==
            "taxi";

    print('............... Entering .....................');
    final completeRideFuture = isTaxi
        ? _vihicalRideCompleteOrderApiController.payOnlineRideCompletePayment(
            payment_id: _orderDetailsController
                    .rideOrderDetails.value?.data?.paymentMethod?.id
                    .toString() ??
                '',
            context: context,
            payment_img: "",
            uid: "$_userId",
            transaction_id: "$transaction_id",
            request_id: _orderDetailsController
                    .rideOrderDetails.value?.data?.orderId
                    .toString() ??
                '',
            // request_id: widget.requestId,
            razorpay_signature: razorpay_signature!,
            razorpayOrderId: "$razorpayOrderId",
            payment_method: payment_method ?? '')
        : _vihicalRideCompleteOrderApiController.payOnlineRideCompletePayment(
            payment_id: _orderDetailsController
                    .rideOrderDetails.value?.data?.paymentMethod?.id
                    .toString() ??
                '',
            context: context,
            payment_img: "",
            uid: "$_userId",
            transaction_id: "$transaction_id",
            request_id: _orderDetailsController
                    .rideOrderDetails.value?.data?.orderId
                    .toString() ??
                '',
            razorpay_signature: razorpay_signature!,
            razorpayOrderId: "$razorpayOrderId",
            payment_method: payment_method ?? '');

    completeRideFuture.then((value) {
      debugPrint("Vehicle ride complete response: $value");
      _resetRideSelection();
      Get.offAll(BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (ridecompleterequestid.isNotEmpty) rateBottomSheet();
      });
    });

    // _emitSocketEvent();
  }

  void _emitSocketEvent() {
    _socket.emit('Vehicle_P_Change', {
      'userid': _userId,
      'd_id': driver_id,
      'payment_id': _paymentId,
    });

    _socket.emit('Vehicle_Ride_Complete', {
      'd_id': driver_id,
      'request_id': ridecompleterequestid,
    });
  }

  void _handleWalletToggle(bool value) {
    setState(() {
      _switchValue = value;
      _walletMain = _walletAmount;
    });

    if (_switchValue) {
      _applyWalletPayment();
    } else {
      _resetWalletPayment();
    }
  }

  void _applyWalletPayment() {
    if (finaltotal > _walletAmount) {
      // Ride costs more than wallet — use entire wallet
      _walletValue = _walletAmount;
      finaltotal -= _walletValue;
      _walletAmount = 0;
    } else {
      // Wallet covers the entire ride
      _walletValue = finaltotal.toDouble();
      finaltotal = 0;
      _walletAmount = _walletMain - _walletValue;
    }
    debugPrint(
        "Wallet applied: $_walletValue, Remaining wallet: $_walletAmount");
  }

  void _resetWalletPayment() {
    _walletAmount = _walletAmountCondition;
    finaltotal = _finalTotalSeconds;
    _walletValue = 0;
    debugPrint("Wallet reset to: $_walletAmount");
  }

  void _handlePaymentSelection(int index) {
    final paymentItem =
        _paymentGetApiController.paymentgetwayapi!.paymentList![index];

    if (_isFreeRide) {
      debugPrint("Cannot select payment, total is 0");
      return;
    }

    // When payment method is already locked by the backend, only allow
    // re-triggering the same method (e.g. tapping "Pay Online" to open
    // Razorpay again). Block switching to a different method.
    if (_isPaymentLocked) {
      final lockedMethodId = _orderDetailsController
          .rideOrderDetails.value?.data?.paymentMethod?.id;
      final tappedMethodId = paymentItem.id?.toString();
      if (tappedMethodId != lockedMethodId) {
        showAppToast("You cannot change payment mode once ride is completed");
        return;
      }
    }

    setState(() {
      _paymentIndex = index;
      _paymentId = paymentItem.id!;
    });

    if ((paymentItem.name ?? "") == "Pay Online") {
      _onMakeOnlinePayment();
    }
  }

  /// Called when user taps "Confirm & Pay" after selecting a payment method.
  /// Updates the backend with the chosen method, then proceeds accordingly.
  Future<void> _onConfirmPayment() async {
    final paymentList = _paymentGetApiController.paymentgetwayapi?.paymentList;
    if (paymentList == null || paymentList.isEmpty) {
      showAppToast("Please select a payment method");
      return;
    }

    final selectedPayment = paymentList[_paymentIndex];
    final selectedId = selectedPayment.id?.toString() ?? '';
    final selectedName = (selectedPayment.name ?? '').trim().toLowerCase();

    if (selectedId.isEmpty) {
      showAppToast("Please select a payment method");
      return;
    }

    // 1. Update payment method on backend
    final updated = await _paymentGetApiController.updatePaymentApi(
      context: context,
      uid: _userId.toString(),
      requestId: widget.requestId,
      paymentId: selectedId,
    );

    if (!updated || !mounted) return;

    // 2. Re-fetch order details so we get the updated payment_method & order_id
    final orderSuccess = await _orderDetailsController.fetchOrderDetails(
      uid: _userId.toString(),
      orderId: widget.requestId,
      type: widget.bookingType,
    );

    if (!orderSuccess || !mounted) return;

    // 3. Route based on selected method
    if (selectedName == 'pay online') {
      // If a Razorpay order already exists (backend pre-created), use it directly
      if (_orderDetailsController.razorPayOrderIdDetails.value != null) {
        _processRazorPayPayment();
      } else {
        // Create Razorpay order for the active ride using the new endpoint
        final driverId = _orderDetailsController
            .rideOrderDetails.value?.data?.driver?.id
            ?.toString();
        final razorResult =
            await _orderDetailsController.createRazorpayOrderForActiveRide(
          uid: _userId.toString(),
          requestId: widget.requestId,
          driverId: driverId,
        );
        if (!mounted) return;
        if (razorResult == "wallet_covered") {
          showAppToast("Payment completed via wallet");
          _resetRideSelection();
          Get.offAll(BottomNavBarScreen(selectvihical: false));
          Future.delayed(const Duration(milliseconds: 500), () {
            if (ridecompleterequestid.isNotEmpty) rateBottomSheet();
          });
          return;
        }
        if (razorResult != "success") return;
        _isActiveRidePayment = true;
        _processRazorPayPayment();
      }
    } else if (selectedId == '9') {
      // Postpaid — navigate to ride detail
      _resetRideSelection();
      Get.offAll(MyRideDetailScreen(
        request_id: widget.requestId,
        status: "completed",
      ));
    } else {
      // Cash or other — complete ride
      _completeFreeRide();
    }
  }

  void _processPayment() {
    // _emitSocketEvent();

    // final selectedPayment =
    //     _paymentGetApiController.paymentgetwayapi!.paymentList![_paymentIndex];

    // if (selectedPayment.id == 1) {
    _processRazorPayPayment();

    // else if (selectedPayment.id == 9) {
    //   _completeRideAndShowRating();
    // }
    // else {
    //   _showInvalidPaymentMessage();
    // }
  }

  bool get _isFreeRide =>
      _orderDetailsController
          .rideOrderDetails.value?.data?.paymentDetails?.finalPaidAmount ==
      0.0;

  bool get _isPaymentLocked =>
      _orderDetailsController.rideOrderDetails.value?.data?.paymentMethod?.id !=
      null;

  bool get _isPaymentDisabled => _isFreeRide || _isPaymentLocked;

  void _completeFreeRide() {
    _vihicalRideCompleteOrderApiController
        .vihicalridecomplete(
      payment_id: "",
      context: context,
      payment_img: "",
      uid: "$_userId",
      d_id: "$driver_id",
      request_id: "$request_id",
      wallet: "$_walletValue",
    )
        .then((value) {
      _emitSocketEvent();
      _resetRideSelection();
      Get.offAll(BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (ridecompleterequestid.isNotEmpty) rateBottomSheet();
      });
    });
  }

  void _processRazorPayPayment() {
    final paymentKey = _paymentGetApiController
        .paymentgetwayapi!.paymentList![_paymentIndex].attribute
        .toString();

    print(
        '..................${_orderDetailsController.razorPayOrderIdDetails.value?.razorpayKeyId} .............');
    print(
        '..................${_orderDetailsController.razorPayOrderIdDetails.value?.razorpayOrderId} .............');
    print(
        '..................${_orderDetailsController.rideOrderDetails.value?.data?.paymentDetails?.finalPaidAmount} .............');

    _razorPayClass.openCheckout(
      // key: 'rzp_test_Rn3pWJq83UqioO',
      key:
          _orderDetailsController.razorPayOrderIdDetails.value?.razorpayKeyId ??
              '',
      // key: 'rzp_test_Rn3pWJq83UqioO',
      // amount: '$finaltotal',
      razorOrderId: _orderDetailsController
              .razorPayOrderIdDetails.value?.razorpayOrderId ??
          '',
      // amount: '1',
      amount:
          '${_orderDetailsController.rideOrderDetails.value?.data?.paymentDetails?.finalPaidAmount ?? ''}',
      number: '${_decodeUid['phone']}',
      name: '${_decodeUid['name']}',
      customerId: _orderDetailsController
          .razorPayOrderIdDetails.value?.razorpayCustomerId,
    );
  }

  void _showInvalidPaymentMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Not Valid'.tr,
            style: TextStyle(color: toastSnackbarTextColor)),
        backgroundColor: toastSnackbarBackgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _pickImage1() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage1 = File(pickedFile.path);
      });
    }
  }

  Widget _buildRideCompletionHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theamcolor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_rounded,
                size: 48,
                color: theamcolor,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "Ride Completed".tr,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A1A1A),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Here's your fare summary",
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 13,
              color: Colors.grey.shade500,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Future<void> _refreshOrderDetails() async {
    bool success = await _orderDetailsController.fetchOrderDetails(
      uid: _userId.toString(),
      orderId: widget.requestId,
      type: widget.bookingType,
    );

    if (!success || !mounted) return;

    // If backend has a valid order_id (post-completion), fetch Razorpay details
    final orderId =
        _orderDetailsController.rideOrderDetails.value?.data?.orderId;
    if (orderId != null && orderId > 0) {
      _isActiveRidePayment = false;
      await _orderDetailsController.fetchRazorOrderIdDetails(
        uid: _userId.toString(),
        orderId: orderId.toString(),
      );
    }

    if (mounted) setState(() {});
  }

  Widget _buildFareCard() {
    final paymentDetails = _orderDetailsController
        .rideOrderDetails.value?.data?.paymentDetails;
    final finalAmount = paymentDetails?.finalPaidAmount ?? 0.0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Column(
        children: [
          // Fare breakdown rows
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                _buildFareRow("Ride Charges".tr,
                    (paymentDetails?.baseFare ?? 0).toStringAsFixed(2)),
                if (paymentDetails?.couponDiscount != 0.0)
                  _buildFareRow("Discount".tr,
                      (paymentDetails?.couponDiscount ?? 0).toStringAsFixed(2),
                      isDiscount: true),
                if (paymentDetails?.waitTimeFee != 0.0)
                  _buildFareRow(
                    "Wait Time".tr,
                    additionaltotal.toStringAsFixed(2),
                  ),
                if (paymentDetails?.weatherSurcharge != 0)
                  _buildFareRow("Weather Charge".tr,
                      (paymentDetails?.weatherSurcharge ?? 0).toStringAsFixed(2)),
                if (paymentDetails?.tip != 0.0)
                  _buildFareRow(
                      "Tip".tr, (paymentDetails?.tip ?? 0).toStringAsFixed(2)),
                if (platformfee != 0)
                  _buildFareRow("Platform Fee".tr,
                      (paymentDetails?.platformFee ?? 0).toStringAsFixed(2)),
                if ((paymentDetails?.rideGstAmount ?? 0) > 0)
                  _buildFareRow(
                    "${(paymentDetails?.rideGstPercent != null && (paymentDetails?.rideGstPercent ?? 0) > 0) ? 'Ride GST'.tr + ' (${paymentDetails!.rideGstPercent!.toStringAsFixed(0)}%)' : 'Ride GST'.tr}",
                    paymentDetails?.rideGstAmount?.toStringAsFixed(2) ?? '0',
                  ),
                if ((paymentDetails?.userPlatformGstAmount ?? 0) > 0)
                  _buildFareRow(
                    "${(paymentDetails?.userPlatformGstPercent != null && (paymentDetails?.userPlatformGstPercent ?? 0) > 0) ? 'Platform GST'.tr + ' (${paymentDetails!.userPlatformGstPercent!.toStringAsFixed(0)}%)' : 'Platform GST'.tr}",
                    paymentDetails?.userPlatformGstAmount?.toStringAsFixed(2) ?? '0',
                  ),
                if ((paymentDetails?.walletPayment ?? 0) > 0)
                  _buildFareRow(
                      "Wallet".tr,
                      paymentDetails?.walletPayment?.toStringAsFixed(2) ??
                          '0.00',
                      isDiscount: true),
                if ((paymentDetails?.cancellationChargeApplied ?? 0) > 0)
                  _buildFareRow(
                    "Previous Cancellation".tr,
                    (paymentDetails?.cancellationChargeApplied ?? 0)
                        .toStringAsFixed(2),
                  ),
              ],
            ),
          ),

          // Divider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Divider(color: Colors.grey.shade200, height: 1),
          ),

          // Total amount
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  "Amount to be paid".tr,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A1A),
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: theamcolor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "$_currency $finalAmount",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1A1A1A),
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFareRow(String title, String amount,
      {bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 13,
              color: Colors.grey.shade500,
              letterSpacing: -0.2,
            ),
          ),
          const Spacer(),
          Text(
            isDiscount
                ? "- $_currency $amount"
                : "$_currency $amount",
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDiscount
                  ? Colors.green.shade600
                  : const Color(0xFF1A1A1A),
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletOption() {
    if (_walletAmountCondition == 0) return const SizedBox();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _switchValue ? theamcolor.withOpacity(0.08) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _switchValue ? theamcolor.withOpacity(0.3) : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theamcolor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.account_balance_wallet_rounded,
                size: 20, color: theamcolor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Use Wallet".tr,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1A1A),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Balance: $_currency${_walletAmount.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 12,
                    color: Colors.grey.shade500,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.8,
            child: CupertinoSwitch(
              value: _switchValue,
              activeColor: theamcolor,
              onChanged: _handleWalletToggle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethods() {
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount:
          _paymentGetApiController.paymentgetwayapi!.paymentList!.length,
      itemBuilder: (BuildContext context, int index) {
        final paymentItem =
            _paymentGetApiController.paymentgetwayapi!.paymentList![index];

        if (paymentItem.status == "0") return const SizedBox();

        return _buildPaymentItem(paymentItem, index);
      },
    );
  }

  Widget _buildPaymentItem(dynamic paymentItem, int index) {
    final isSelected = paymentItem.id.toString() ==
        _orderDetailsController.rideOrderDetails.value?.data?.paymentMethod?.id;

    int id = int.tryParse(_orderDetailsController
                .rideOrderDetails.value?.data?.paymentMethod?.id ??
            '') ??
        0;

    return GestureDetector(
      onTap: () => _handlePaymentSelection(index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? theamcolor.withOpacity(0.08) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? theamcolor.withOpacity(0.4) : Colors.grey.shade200,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
                image: DecorationImage(
                  image: NetworkImage('${paymentItem.image}'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    paymentItem.name.toString(),
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1A1A1A),
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (paymentItem.subTitle != null &&
                      paymentItem.subTitle.toString().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      paymentItem.subTitle.toString(),
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 11,
                        color: Colors.grey.shade500,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Radio<int>(
              value: paymentItem.id!,
              groupValue: id,
              fillColor: WidgetStateProperty.resolveWith<Color>((states) {
                return isSelected ? theamcolor : Colors.grey.shade400;
              }),
              onChanged: (value) => _handlePaymentSelection(index),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _onMakeOnlinePayment,
        style: ElevatedButton.styleFrom(
          backgroundColor: theamcolor,
          foregroundColor: Colors.black87,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.payment_rounded, size: 20, color: const Color(0xFF1A1A1A)),
            const SizedBox(width: 8),
            Text(
              "Make Online Payment".tr,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                fontFamily: AppFonts.fontFamily,
                letterSpacing: -0.3,
                color: const Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Handles "Make Online Payment" button tap.
  /// If a Razorpay order already exists, opens Razorpay directly.
  /// Otherwise, creates one via the active ride endpoint first.
  Future<void> _onMakeOnlinePayment() async {
    final razorOrder = _orderDetailsController.razorPayOrderIdDetails.value;
    final hasValidOrder = razorOrder?.razorpayOrderId != null &&
        (razorOrder?.razorpayOrderId?.isNotEmpty ?? false);

    if (hasValidOrder) {
      // Order already exists — open Razorpay directly
      _processRazorPayPayment();
    } else {
      // No order yet — create one via the active ride endpoint
      final driverId = _orderDetailsController
          .rideOrderDetails.value?.data?.driver?.id
          ?.toString();
      final razorResult =
          await _orderDetailsController.createRazorpayOrderForActiveRide(
        uid: _userId.toString(),
        requestId: widget.requestId,
        driverId: driverId,
      );
      if (!mounted) return;
      if (razorResult == "wallet_covered") {
        showAppToast("Payment completed via wallet");
        _resetRideSelection();
        Get.offAll(BottomNavBarScreen(selectvihical: false));
        return;
      }
      if (razorResult != "success") return;
      _isActiveRidePayment = true;
      _processRazorPayPayment();
    }
  }

  void _resetRideSelection() {
    pickupcontroller.clear();
    dropcontroller.clear();
    latitudepick = 0.0;
    longitudepick = 0.0;
    latitudedrop = 0.0;
    longitudedrop = 0.0;
    picktitle = "";
    picksubtitle = "";
    droptitle = "";
    dropsubtitle = "";
    droptitlelist.clear();
    destinationlat.clear();
    destinationlong.clear();
    textfieldlist.clear();
  }

  @override
  Widget build(BuildContext context) {
    //     onWillPop: () async {
    //   // Prevent going back during payment
    //   final bool? shouldPop = await showDialog(
    //     context: context,
    //     builder: (context) => AlertDialog(
    //       title: Text('Exit Payment'.tr),
    //       content: Text(
    //           'Payment is in progress. Are you sure you want to exit?'.tr),
    //       actions: [
    //         TextButton(
    //           onPressed: () => Navigator.pop(context, false),
    //           child: Text('Cancel'.tr),
    //         ),
    //         TextButton(
    //           onPressed: () => Navigator.pop(context, true),
    //           child: Text('Exit'.tr),
    //         ),
    //       ],
    //     ),
    //   );
    //   return shouldPop ?? false;
    // },

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBar: Obx(() {
        final controller = _orderDetailsController;
        final paymentMethodId =
            controller.rideOrderDetails.value?.data?.paymentMethod?.id;
        final razorOrder = controller.razorPayOrderIdDetails.value;

        // Show "Make Online Payment" when:
        // 1. payment_method.id is '1' (explicitly set by backend), OR
        // 2. A valid Razorpay order has been created (backend created it
        //    even if payment_method is not included in the order response)
        final bool hasRazorOrder = razorOrder?.razorpayOrderId != null &&
            (razorOrder?.razorpayOrderId?.isNotEmpty ?? false);
        final bool isOnlinePayment = paymentMethodId == '1' || hasRazorOrder;

        final bool isPostPaid = paymentMethodId == '9';

        // -------------------------------
        // CASE 1: Online Payment Button
        // -------------------------------
        if (isOnlinePayment) {
          return SafeArea(
            top: false,
            left: false,
            right: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: _buildBottomButton(),
            ),
          );
        }

        // -------------------------------
        // CASE 2: Postpaid -> "Done" Button
        // -------------------------------
        if (isPostPaid) {
          return SafeArea(
            top: false,
            left: false,
            right: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    _resetRideSelection();
                    final requestId = widget.requestId;
                    if (requestId.isNotEmpty) {
                      Get.offAll(MyRideDetailScreen(
                        request_id: requestId,
                        status: "completed",
                      ));
                    } else {
                      Get.offAll(() => BottomNavBarScreen(selectvihical: false));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theamcolor,
                    foregroundColor: Colors.black87,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    "Done".tr,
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
            ),
          );
        }

        // -------------------------------
        // CASE 3: Cash / other non-online method → "Done" (no payment action)
        // -------------------------------
        if (paymentMethodId != null) {
          final amount = controller
                  .rideOrderDetails.value?.data?.paymentDetails?.finalPaidAmount ??
              0.0;
          final methodName = controller
                  .rideOrderDetails.value?.data?.paymentMethod?.name ??
              'Cash';
          return SafeArea(
            top: false,
            left: false,
            right: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: theamcolor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theamcolor.withOpacity(0.2), width: 1),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.payments_outlined, size: 18, color: theamcolor),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            "Pay $_currency $amount to driver ($methodName)",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1A1A1A),
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () {
                        _resetRideSelection();
                        Get.offAll(BottomNavBarScreen(selectvihical: false));
                        Future.delayed(const Duration(milliseconds: 500), () {
                          if (ridecompleterequestid.isNotEmpty) rateBottomSheet();
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theamcolor,
                        foregroundColor: Colors.black87,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        "Done".tr,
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
                ],
              ),
            ),
          );
        }

        // -------------------------------
        // CASE 4: Status 7 but no method locked yet → select method
        // -------------------------------
        final rideStatus = controller.rideOrderDetails.value?.data?.status;
        if (rideStatus == '7') {
          return SafeArea(
            top: false,
            left: false,
            right: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _onConfirmPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theamcolor,
                    foregroundColor: Colors.black87,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    "Confirm & Pay".tr,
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
            ),
          );
        }

        // -------------------------------
        // CASE 4: Waiting for Ride Complete
        // -------------------------------
        return SafeArea(
          top: false,
          left: false,
          right: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: theamcolor, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theamcolor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Waiting For Ride Complete",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        fontFamily: AppFonts.fontFamily,
                        letterSpacing: -0.3,
                        color: theamcolor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
      body: GetX<OrderDetailsController>(builder: (controller) {
        return controller.isLoading.value
            ? const Center(
                child: PleaseWaitWidget(textColor: Colors.black87),
              )
            : RefreshIndicator(
                onRefresh: _refreshOrderDetails,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ride Completion Header
                      _buildRideCompletionHeader(),

                      // Fare Breakdown Card
                      _buildFareCard(),

                      // Only show payment method selection when method is not yet determined
                      if (!_isPaymentLocked &&
                          _orderDetailsController
                                  .razorPayOrderIdDetails.value ==
                              null) ...[
                        const SizedBox(height: 16),

                        // Wallet option
                        _buildWalletOption(),

                        const SizedBox(height: 16),

                        // Payment methods header
                        Text(
                          "Select Payment Method".tr,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1A1A1A),
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Payment Methods List
                        Expanded(
                          child: _paymentGetApiController.isLoading
                              ? const Center(
                                  child: PleaseWaitWidget(
                                      textColor: Colors.black87))
                              : _buildPaymentMethods(),
                        ),
                      ] else
                        const Spacer(),
                    ],
                  ),
                ),
              );
      }),
    );
  }

  @override
  @override
  void dispose() {
    RideCompletePaymentScreen.isOpen = false;
    // Remove only our listeners — do NOT disconnect the global socket
    _socket.off('Ride_Complete_Notify');
    _socket.off('Parcel_Ride_Complete_Notify');
    super.dispose();
  }
}
