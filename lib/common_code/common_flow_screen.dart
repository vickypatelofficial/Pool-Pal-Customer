// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/api_code/resend_request_api_controller.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/rider_matching_screen.dart';
import 'package:poolpal/common_code/location_widget.dart';
import 'package:poolpal/common_code/theme_data.dart';
import 'package:poolpal/common_code/tip_controller.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
import '../api_code/add_vehical_api_controller.dart';
import '../api_code/timeout_request_api_controller.dart';
import '../api_code/upcoming_request_controller.dart';
import '../api_code/cancel_rason_request_api_controller.dart';
import '../api_code/remove_request.dart';
import '../api_code/review_api_controller.dart';
import '../api_code/review_data_api_controller.dart';
import '../api_code/vihical_calculate_api_controller.dart';
import '../api_code/vihical_driver_detail_api_controller.dart';
import '../api_code/vihical_ride_cancel.dart';
import '../api_code/vihical_midtrip_cancel.dart';
import '../api_code/vihical_ride_complete_order_api_controller.dart';
import '../app_screen/counter_bottom_sheet.dart';
import '../app_screen/driver_detail_screen.dart';
import '../app_screen/driver_startride_screen.dart';
import '../app_screen/home_screen.dart';
import '../app_screen/map_screen.dart';
import '../app_screen/my_ride_screen.dart';
import '../app_screen/pickup_drop_point_screen.dart';
import '../app_screen/ride_complete_payment_screen.dart';
import 'colore_screen.dart';
import 'common_button.dart';
import 'config.dart';
import '../services/customer_location_service.dart';
import 'package:lottie/lottie.dart' as lottie;
import 'please_wait_widget.dart';
import 'ride_confirmation_popup.dart';
import 'common_parcel_flow_screen.dart';
import '../timer_screen.dart';

/// Safe alternative to Get.back() that avoids the GetX snackbar
/// LateInitializationError crash when no snackbar is currently showing.
void safeBack() {
  final ctx = Get.context;
  if (ctx != null && Navigator.of(ctx).canPop()) {
    Navigator.of(ctx).pop();
  }
}

bool cancelloader = false;

/// Polls for driver acceptance when socket event is missed (e.g. connection issue)
class _DriverAcceptPollingWrapper extends StatefulWidget {
  final Widget child;
  final BuildContext sheetContext;
  final String uid;

  const _DriverAcceptPollingWrapper({
    required this.child,
    required this.sheetContext,
    required this.uid,
  });

  @override
  State<_DriverAcceptPollingWrapper> createState() =>
      _DriverAcceptPollingWrapperState();
}

class _DriverAcceptPollingWrapperState
    extends State<_DriverAcceptPollingWrapper> {
  Timer? _pollTimer;
  bool _driverFound = false;

  @override
  void initState() {
    super.initState();
    _pollTimer =
        Timer.periodic(const Duration(seconds: 8), (_) => _checkDriverAccept());
  }

  bool _isPolling = false;
  Future<void> _checkDriverAccept() async {
    if (_driverFound || _isPolling || cancelloader) return;
    _isPolling = true;
    try {
      final addController = Get.find<AddVihicalCalculateController>();
      final requestId = addController.addVihicalCalculateModel?.id?.toString();
      if (requestId == null) return;

      final upcomingController = Get.find<UpcomingRequestController>();
      await upcomingController.upcomingRequestApi(uid: widget.uid);

      final list =
          upcomingController.allRequestDataModelupcoming.value?.reuqestList;
      if (list == null || list.isEmpty) {
        // Request list is empty — request was removed/timed out.
        // Just close the sheet; HomeScreen is already in the back stack.
        _driverFound = true;
        _pollTimer?.cancel();
        safeBack();
        return;
      }

      for (final req in list) {
        // Status "0" = pending/searching
        // Status "1","2","3" = driver accepted/arriving/arrived
        // Status "4" = cancelled
        // Status "5","6" = ride in progress
        // Status "7" = payment pending
        // Status "8","9","10" = completed/settled
        final status = req.status?.toString() ?? "0";
        const activeStatuses = {"1", "2", "3", "5", "6", "7"};
        const cancelledStatuses = {"4", "8", "9", "10"};
        final isActiveRide = activeStatuses.contains(status);

        if (isActiveRide) {
          _driverFound = true;
          loadertimer = true;
          _pollTimer?.cancel();
          if (!mounted) return;
          safeBack();
          final validContext = Get.context ?? widget.sheetContext;
          Get.find<GlobalDriverAcceptClass>().driverdetailfunction(
            context: validContext,
            lat: latitudepick,
            long: longitudepick,
            d_id: req.dId.toString(),
            request_id: req.id.toString(),
          );
          return;
        } else if (cancelledStatuses.contains(status)) {
          // Ride was cancelled externally — close the sheet, go back.
          _driverFound = true;
          _pollTimer?.cancel();
          safeBack();
          return;
        }
      }
    } finally {
      _isPolling = false;
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future commonbottomsheetrequestsend({required context, required String uid}) {
  // Ensure the shared socket is alive before registering listeners
  ensureCustomerSocketConnected();

  // Set up socket listener for driver acceptance
  socket.off('acceptvehrequest$useridgloable'); // Remove any existing listener
  socket.on('acceptvehrequest$useridgloable', (acceptvehrequest) {
    print("++++++ /acceptvehrequest common_flow/ ++++ :---  $acceptvehrequest");
    print("acceptvehrequest is of type: ${acceptvehrequest.runtimeType}");

    if (!acceptvehrequest["c_id"]
        .toString()
        .contains(useridgloable.toString())) {
      return;
    }

    // De-dup: driver sends two acceptvehrequest events (an early one the
    // moment the HTTP claim lands, then an authoritative one after the
    // driver's check_vehicle_request resolves). Ignore duplicates so we
    // don't start two navigation flows for the same accept.
    if (loadertimer) {
      print("acceptvehrequest ignored — already handled (loadertimer=true)");
      return;
    }

    // Ignore the "early" event — it carries the original request_id, which
    // can be stale after a tip bump (backend creates a new active-ride row
    // with a different id). The authoritative event arrives ~1s later with
    // `cart_id` set to the correct active-ride id. If the authoritative
    // event never shows up, the 8s polling wrapper will catch the accept
    // from the upcoming list.
    final isEarly = acceptvehrequest["early"] == true;
    final cartIdRaw = acceptvehrequest["cart_id"];
    if (isEarly && (cartIdRaw == null || cartIdRaw.toString().isEmpty)) {
      print("acceptvehrequest early event — waiting for authoritative event");
      return;
    }

    // Prefer cart_id (the authoritative active-ride row id) over request_id.
    // After a tip bump the backend assigns a new id to the active-ride row
    // and sends the original request_id as request_id but the new id as
    // cart_id — looking up the driver detail by the stale request_id
    // returns "Ride is already completed" and falls back to the home screen.
    final authoritativeRequestId =
        (cartIdRaw != null && cartIdRaw.toString().isNotEmpty)
            ? cartIdRaw.toString()
            : acceptvehrequest["request_id"].toString();

    print("Driver accepted — using request_id: $authoritativeRequestId "
        "(original request_id: ${acceptvehrequest["request_id"]}, "
        "cart_id: $cartIdRaw)");
    loadertimer = true;

    // Kick the customer-location foreground service NOW — before any
    // navigation. The service runs in its own isolate, so it starts
    // streaming GPS to the driver even if the customer's app is in
    // the background (and the DriverDetailScreen initState that would
    // otherwise trigger the start is delayed/queued). The service is
    // idempotent — DriverDetailScreen's later call will just re-send
    // the same setRoute payload, which is a no-op.
    try {
      debugPrint('🟡 [LiveCustomer/Customer] socket accept handler firing — '
          'about to call CustomerLocationService.start() '
          '(driver=${acceptvehrequest["uid"]} '
          'request=$authoritativeRequestId '
          'c=$useridgloable)');
      CustomerLocationService.start(
        driverId: acceptvehrequest["uid"].toString(),
        requestId: authoritativeRequestId,
        customerId: useridgloable.toString(),
        socketUrl: Config.imageurl,
      );
    } catch (e) {
      debugPrint('🟡 [LiveCustomer/Customer] CustomerLocationService.start '
          'FAILED in accept handler: $e');
    }

    // Close the bottom sheet first
    safeBack();

    // Use Get.context which is always valid, or navigate directly
    final validContext = Get.context;
    if (validContext != null) {
      Get.find<GlobalDriverAcceptClass>().driverdetailfunction(
        context: validContext,
        lat: latitudepick,
        long: longitudepick,
        d_id: acceptvehrequest["uid"].toString(),
        request_id: authoritativeRequestId,
      );
    } else {
      // Fallback: Navigate directly to DriverDetailScreen
      Get.to(() => DriverDetailScreen(lat: latitudepick, long: longitudepick));
    }
  });

  // Set up socket listener for parcel delivery acceptance
  socket.off(
      'accept_parcel_delivery$parcel_useridgloable'); // Remove any existing listener
  socket.on('accept_parcel_delivery$parcel_useridgloable', (acceptvehrequest) {
    print(
        "++++++ /accept_parcel_delivery common_flow/ ++++ :---  $acceptvehrequest");

    if (!acceptvehrequest["c_id"]
        .toString()
        .contains(useridgloable.toString())) {
      return;
    }

    // De-dup: ignore duplicate events for the same accept.
    if (loadertimer) {
      print(
          "accept_parcel_delivery ignored — already handled (loadertimer=true)");
      return;
    }

    // Ignore the "early" event without cart_id — wait for the authoritative
    // event or let the polling wrapper catch it. See the vehicle listener
    // above for the full explanation of the tip-bump id-mismatch issue.
    final isEarly = acceptvehrequest["early"] == true;
    final cartIdRaw = acceptvehrequest["cart_id"];
    if (isEarly && (cartIdRaw == null || cartIdRaw.toString().isEmpty)) {
      print(
          "accept_parcel_delivery early event — waiting for authoritative event");
      return;
    }

    // Prefer cart_id over request_id (authoritative active-ride row id).
    final authoritativeRequestId =
        (cartIdRaw != null && cartIdRaw.toString().isNotEmpty)
            ? cartIdRaw.toString()
            : acceptvehrequest["request_id"].toString();

    print("Parcel driver accepted — using request_id: $authoritativeRequestId "
        "(original request_id: ${acceptvehrequest["request_id"]}, "
        "cart_id: $cartIdRaw)");
    loadertimer = true;

    // Close the bottom sheet first
    safeBack();

    // Use Get.context which is always valid
    final validContext = Get.context;
    if (validContext != null) {
      Get.find<GlobalParcelDriverAcceptClass>().driverdetailfunction(
        context: validContext,
        lat: latitudepick,
        long: longitudepick,
        d_id: acceptvehrequest["uid"].toString(),
        request_id: authoritativeRequestId,
      );
    }
  });

  RemoveRequest removeRequest = Get.put(RemoveRequest());
  VihicalCalculateController vihicalCalculateController =
      Get.put(VihicalCalculateController());
  TipController tipController = Get.put(TipController());

  ResendRequestApiController resendRequestApiController =
      Get.put(ResendRequestApiController());

  AddVihicalCalculateController addVihicalCalculateController =
      Get.put(AddVihicalCalculateController());

  Get.put(TimeoutRequestApiController());

  CancelRasonRequestApiController cancelRasonRequestApiController =
      Get.put(CancelRasonRequestApiController());
  VihicalCancelRideApiController vihicalCancelRideApiController =
      Get.put(VihicalCancelRideApiController());

  String cancel_id = "";

  return Get.bottomSheet(
    enableDrag: false,
    isDismissible: false,
    isScrollControlled: true,
    _DriverAcceptPollingWrapper(
      sheetContext: context,
      uid: uid,
      child: StatefulBuilder(
        builder: (context, setState) {
          void showCancelDialog() {
            if (cancelloader) return;
            cancelRasonRequestApiController.cancelreasonApi(
              context,
              requestId: request_id.isNotEmpty ? request_id : null,
            );
            int selectedReasonIndex = -1;
            String selectedCancelId = "";
            Get.bottomSheet(
              isScrollControlled: true,
              StatefulBuilder(
                builder: (context, setState) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.85,
                        ),
                        width: Get.width,
                        decoration: BoxDecoration(
                          color: notifier.containercolore,
                          borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(20),
                              topRight: Radius.circular(20)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 14),
                                Center(
                                  child: Container(
                                    height: 4,
                                    width: 36,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  "Why Do You Want To\nCancel This Ride?".tr,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: notifier.textColor,
                                    letterSpacing: -0.5,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "Please select a reason for cancellation".tr,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: notifier.textColor.withOpacity(0.5),
                                    letterSpacing: -0.3,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                GetBuilder<CancelRasonRequestApiController>(
                                  builder: (controller) {
                                    if (controller.isLoading ||
                                        controller.cancelReasonModel == null ||
                                        controller.cancelReasonModel!
                                                .rideCancelList ==
                                            null) {
                                      return const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 30),
                                        child: Center(
                                            child: CircularProgressIndicator()),
                                      );
                                    }
                                    return StatefulBuilder(
                                      builder: (context, setStateInner) {
                                        return ListView.builder(
                                          padding: EdgeInsets.zero,
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemCount: controller
                                              .cancelReasonModel!
                                              .rideCancelList!
                                              .length,
                                          itemBuilder: (context, index) {
                                            bool isSelected =
                                                selectedReasonIndex == index;
                                            return InkWell(
                                              onTap: () {
                                                setStateInner(() {
                                                  selectedReasonIndex = index;
                                                  selectedCancelId = controller
                                                      .cancelReasonModel!
                                                      .rideCancelList![index]
                                                      .id
                                                      .toString();
                                                });
                                              },
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 12),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        "${controller.cancelReasonModel!.rideCancelList![index].title}",
                                                        style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          color: notifier
                                                              .textColor,
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w400,
                                                          height: 1.02,
                                                          letterSpacing: -0.55,
                                                        ),
                                                      ),
                                                    ),
                                                    Container(
                                                      width: 22,
                                                      height: 22,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        border: Border.all(
                                                          color: isSelected
                                                              ? theamcolor
                                                              : Colors
                                                                  .grey[400]!,
                                                          width: 2,
                                                        ),
                                                      ),
                                                      child: isSelected
                                                          ? Center(
                                                              child: Container(
                                                                width: 12,
                                                                height: 12,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  shape: BoxShape
                                                                      .circle,
                                                                  color:
                                                                      theamcolor,
                                                                ),
                                                              ),
                                                            )
                                                          : null,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 20),
                                SafeArea(
                                  top: false,
                                  bottom: true,
                                  child: Column(
                                    children: [
                                      SizedBox(
                                        width: double.infinity,
                                        height: 52,
                                        child: StatefulBuilder(
                                          builder: (context, setInner) {
                                            return ElevatedButton(
                                              onPressed: cancelloader
                                                  ? null
                                                  : () {
                                                      if (selectedCancelId
                                                          .isEmpty) {
                                                        showAppToast(
                                                            "Please select a reason for cancellation"
                                                                .tr);
                                                        return;
                                                      }
                                                      setInner(() =>
                                                          cancelloader = true);
                                                      socket.off(
                                                          'acceptvehrequest$useridgloable');
                                                      removeRequest
                                                          .removeApi(
                                                              uid: useridgloable
                                                                  .toString())
                                                          .then((value) {
                                                        socket.emit(
                                                            'AcceRemoveOther', {
                                                          'requestid':
                                                              request_id,
                                                          'driverid':
                                                              vihicalCalculateController
                                                                  .vihicalCalculateModel
                                                                  ?.driverId,
                                                        });
                                                        try {
                                                          Get.find<
                                                                  UpcomingRequestController>()
                                                              .allRequestDataModelupcoming
                                                              .value = null;
                                                        } catch (_) {}
                                                        clearSearchStart();
                                                        cancelloader = false;
                                                        resetSocketState();
                                                        // Close cancel-reason sheet, then finding-drivers sheet
                                                        safeBack();
                                                        safeBack();
                                                      });
                                                    },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: theamcolor,
                                                elevation: 0,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                              ),
                                              child: cancelloader
                                                  ? SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2.5,
                                                        color: Colors.black,
                                                      ),
                                                    )
                                                  : Text(
                                                      "Cancel Ride",
                                                      style: TextStyle(
                                                        fontFamily:
                                                            AppFonts.fontFamily,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.black,
                                                        letterSpacing: -0.3,
                                                      ),
                                                    ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      InkWell(
                                        onTap: () => safeBack(),
                                        child: Container(
                                          width: double.infinity,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: Colors.grey[300]!,
                                              width: 1,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              "Keep Searching",
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: notifier.textColor,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 64),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 64),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: -45,
                        right: 10,
                        child: InkWell(
                          onTap: () => safeBack(),
                          child: Container(
                            height: 40,
                            width: 40,
                            decoration: BoxDecoration(
                              color: notifier.containercolore,
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 5,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                Icons.close,
                                color: notifier.textColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          }

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) showCancelDialog();
            },
            child: Container(
              width: Get.width,
              decoration: BoxDecoration(
                color: notifier.containercolore,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 24,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // ── Drag handle ───────────────────────────────────
                      const SizedBox(height: 10),
                      Center(
                        child: Container(
                          height: 4,
                          width: 40,
                          decoration: BoxDecoration(
                            color: notifier.isDark
                                ? Colors.white24
                                : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Header: pulsing dot + title ───────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _PulsingDot(color: const Color(0xFFF6C945)),
                          const SizedBox(width: 8),
                          Text(
                            "Finding Drivers Nearby",
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: notifier.textColor,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Sit tight — we're matching you with a driver",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: notifier.textColor.withOpacity(0.4),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── GIF — compact, centred ────────────────────────
                      SizedBox(
                        height: 110,
                        child: Image.asset(
                          'assets/images/search.gif',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.search_rounded,
                            size: 56,
                            color: Color(0xFFF6C945),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Search timer ──────────────────────────────────
                      const CounterBottomSheet(),
                      const SizedBox(height: 20),

                      // ── Vehicle + price card ──────────────────────────
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: notifier.isDark
                              ? Colors.white.withOpacity(0.05)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: notifier.isDark
                                ? Colors.white.withOpacity(0.08)
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Vehicle image pill
                            Container(
                              height: 60,
                              width: 80,
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFFF6C945).withOpacity(0.10),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: vihicalimage.isNotEmpty &&
                                      vihicalimage.startsWith('assets/')
                                  ? Image.asset(vihicalimage,
                                      fit: BoxFit.contain)
                                  : vihicalimage.isNotEmpty &&
                                          vihicalimage != 'null'
                                      ? Image.network(vihicalimage,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              Image.asset(
                                                  'assets/images/Motorcycle.png',
                                                  fit: BoxFit.contain))
                                      : Image.asset(
                                          'assets/images/Motorcycle.png',
                                          fit: BoxFit.contain),
                            ),
                            const SizedBox(width: 14),
                            // Name + meta
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vihicalname,
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: notifier.textColor,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      const Icon(Icons.navigation_rounded,
                                          size: 13, color: Color(0xFFF6C945)),
                                      const SizedBox(width: 4),
                                      Text(
                                        "${totalkm.toStringAsFixed(1)} km",
                                        style: TextStyle(
                                          fontFamily: AppFonts.fontFamily,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: notifier.textColor
                                              .withOpacity(0.5),
                                        ),
                                      ),
                                      Container(
                                        width: 3,
                                        height: 3,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade400,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const Icon(Icons.access_time_rounded,
                                          size: 13, color: Color(0xFFF6C945)),
                                      const SizedBox(width: 4),
                                      Text(
                                        "${(int.tryParse(tot_hour) ?? 0) > 0 ? '$tot_hour hr ' : ''}$tot_time min",
                                        style: TextStyle(
                                          fontFamily: AppFonts.fontFamily,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: notifier.textColor
                                              .withOpacity(0.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Price column — the big number shows ONLY the
                            // base fare (vihicalrice). The "+₹X tip" pill
                            // below renders the tip separately, matching the
                            // driver-side display. Showing `totalPrice`
                            // (=vihicalrice+tipPrice) here AND the tip pill
                            // double-counted the tip visually.
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "$globalcurrency${vihicalrice.toStringAsFixed(0)}",
                                  style: const TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFF6C945),
                                    letterSpacing: -0.5,
                                    height: 1,
                                  ),
                                ),
                                if (tipPrice > 0) ...[
                                  const SizedBox(height: 2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6C945)
                                          .withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      "+$globalcurrency${tipPrice.toStringAsFixed(0)} tip",
                                      style: const TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFF6C945),
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Route summary row ─────────────────────────────
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: notifier.isDark
                              ? Colors.white.withOpacity(0.04)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: notifier.isDark
                                ? Colors.white.withOpacity(0.06)
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: RouteCard(
                          pickupTitle: picktitle.isNotEmpty
                              ? picktitle
                              : (picksubtitle.isNotEmpty
                                  ? picksubtitle
                                  : addresspickup?.toString() ?? "Pickup"),
                          pickupSubtitle: picksubtitle,
                          dropTitle: droptitle.isNotEmpty
                              ? droptitle
                              : (dropsubtitle.isNotEmpty
                                  ? dropsubtitle
                                  : "Destination"),
                          dropSubtitle: dropsubtitle,
                          isDark: notifier.isDark,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Tip section ───────────────────────────────────
                      Obx(() {
                        if (tipController.selectedTip.value > 0) {
                          return const SizedBox.shrink();
                        }
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: notifier.isDark
                                ? Colors.white.withOpacity(0.04)
                                : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: notifier.isDark
                                  ? Colors.white.withOpacity(0.06)
                                  : Colors.grey.shade200,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              buildFindingDriversPriceChips(setState),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 20),
                      // Cancel Ride button
                      SafeArea(
                        top: false,
                        bottom: true,
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: Obx(() {
                            final bool locked = uiLocked.value;
                            return ElevatedButton(
                              onPressed: (cancelloader || locked)
                                  ? null
                                  : () {
                                      // commonbottomsheetcancelflow(context: context);

                                      // Get.bottomSheet(StatefulBuilder(
                                      //   builder: (context, setState) {
                                      //     return Stack(
                                      //       clipBehavior: Clip.none,
                                      //       children: [
                                      //         Container(
                                      //           height:
                                      //               MediaQuery.of(context).size.height * 0.75,
                                      //           width: Get.width,
                                      //           decoration: BoxDecoration(
                                      //             color: notifier.containercolore,
                                      //             borderRadius: BorderRadius.only(
                                      //                 topLeft: Radius.circular(15),
                                      //                 topRight: Radius.circular(15)),
                                      //           ),
                                      //           child: Padding(
                                      //             padding: const EdgeInsets.only(
                                      //                 left: 15, right: 15),
                                      //             child: Column(
                                      //               mainAxisAlignment:
                                      //                   MainAxisAlignment.start,
                                      //               crossAxisAlignment:
                                      //                   CrossAxisAlignment.start,
                                      //               children: [
                                      //                 const SizedBox(
                                      //                   height: 20,
                                      //                 ),
                                      //                 Text(
                                      //                   "Why do you want to cancel?",
                                      //                   style: GoogleFonts.roboto(
                                      //                       color: notifier.textColor,
                                      //                       fontSize: 20,
                                      //                       fontWeight: FontWeight.bold),
                                      //                 ),
                                      //                 const SizedBox(
                                      //                   height: 10,
                                      //                 ),
                                      //                 Text(
                                      //                   "Please provide the reason for cancellation",
                                      //                   style: GoogleFonts.roboto(
                                      //                       color: notifier.textColor),
                                      //                 ),
                                      //                 const SizedBox(
                                      //                   height: 20,
                                      //                 ),
                                      //                 Expanded(
                                      //                   child: ListView.separated(
                                      //                       // physics: const NeverScrollableScrollPhysics(),
                                      //                       separatorBuilder:
                                      //                           (context, index) {
                                      //                         return const SizedBox(
                                      //                           width: 0,
                                      //                         );
                                      //                       },
                                      //                       shrinkWrap: true,
                                      //                       scrollDirection: Axis.vertical,
                                      //                       itemCount:
                                      //                           cancelRasonRequestApiController
                                      //                               .cancelReasonModel!
                                      //                               .rideCancelList!
                                      //                               .length,
                                      //                       itemBuilder:
                                      //                           (BuildContext context,
                                      //                               int index) {
                                      //                         return Padding(
                                      //                           padding:
                                      //                               const EdgeInsets.only(
                                      //                                   left: 10, right: 10),
                                      //                           child: Column(
                                      //                             children: [
                                      //                               InkWell(
                                      //                                 onTap: () {
                                      //                                   setState(() {
                                      //                                     cancel_id = cancelRasonRequestApiController
                                      //                                         .cancelReasonModel!
                                      //                                         .rideCancelList![
                                      //                                             index]
                                      //                                         .id
                                      //                                         .toString();
                                      //                                     safeBack();
                                      //                                     Get.bottomSheet(
                                      //                                       StatefulBuilder(
                                      //                                         builder: (context,
                                      //                                             setState) {
                                      //                                           return Stack(
                                      //                                             clipBehavior:
                                      //                                                 Clip.none,
                                      //                                             children: [
                                      //                                               Container(
                                      //                                                 constraints:
                                      //                                                     BoxConstraints(
                                      //                                                   maxHeight:
                                      //                                                       MediaQuery.of(context).size.height * 0.85,
                                      //                                                 ),
                                      //                                                 width: Get
                                      //                                                     .width,
                                      //                                                 decoration:
                                      //                                                     BoxDecoration(
                                      //                                                   color:
                                      //                                                       notifier.containercolore,
                                      //                                                   borderRadius:
                                      //                                                       const BorderRadius.only(
                                      //                                                     topLeft:
                                      //                                                         Radius.circular(15),
                                      //                                                     topRight:
                                      //                                                         Radius.circular(15),
                                      //                                                   ),
                                      //                                                 ),
                                      //                                                 child:
                                      //                                                     Padding(
                                      //                                                   padding: const EdgeInsets
                                      //                                                       .symmetric(
                                      //                                                       horizontal: 15),
                                      //                                                   child:
                                      //                                                       SingleChildScrollView(
                                      //                                                     // physics:
                                      //                                                     //     const BouncingScrollPhysics(),
                                      //                                                     child:
                                      //                                                         Column(
                                      //                                                       mainAxisSize: MainAxisSize.min,
                                      //                                                       children: [
                                      //                                                         const SizedBox(height: 12),

                                      //                                                         /// Drag handle
                                      //                                                         Center(
                                      //                                                           child: Container(
                                      //                                                             height: 5,
                                      //                                                             width: 50,
                                      //                                                             decoration: BoxDecoration(
                                      //                                                               color: Colors.grey.withOpacity(0.4),
                                      //                                                               borderRadius: BorderRadius.circular(10),
                                      //                                                             ),
                                      //                                                           ),
                                      //                                                         ),

                                      //                                                         const SizedBox(height: 8),

                                      //                                                         /// Lottie animation
                                      //                                                         lottie.Lottie.asset(
                                      //                                                           "assets/lottie/canceljson.json",
                                      //                                                           height: 180,
                                      //                                                           repeat: true,
                                      //                                                         ),

                                      //                                                         const SizedBox(height: 12),

                                      //                                                         /// Title
                                      //                                                         Text(
                                      //                                                           "Are you sure you want to cancel this ride?",
                                      //                                                           textAlign: TextAlign.center,
                                      //                                                           style: GoogleFonts.roboto(
                                      //                                                             color: notifier.textColor,
                                      //                                                             fontSize: 20,
                                      //                                                             fontWeight: FontWeight.w600,
                                      //                                                             height: 1.3,
                                      //                                                           ),
                                      //                                                         ),

                                      //                                                         const SizedBox(height: 16),

                                      //                                                         /// Subtitle
                                      //                                                         Text(
                                      //                                                           "We have found captains near you. Please wait a moment — your ride should be confirmed any minute.",
                                      //                                                           textAlign: TextAlign.center,
                                      //                                                           style: GoogleFonts.roboto(
                                      //                                                             color: notifier.textColor.withOpacity(0.8),
                                      //                                                             fontSize: 15,
                                      //                                                             height: 1.4,
                                      //                                                           ),
                                      //                                                         ),

                                      //                                                         const SizedBox(height: 24),

                                      //                                                         /// Buttons
                                      //                                                         CommonOutLineButton(
                                      //                                                           bordercolore: theamcolore,
                                      //                                                           onPressed1: () {
                                      //                                                             safeBack();
                                      //                                                           },
                                      //                                                           context: context,
                                      //                                                           clore: theamcolore,
                                      //                                                           txt1: "Keep Searching",
                                      //                                                         ),
                                      //                                                         const SizedBox(height: 12),

                                      //                                                         CommonButton(
                                      //                                                           containcolore: theamcolore,
                                      //                                                           onPressed1: () {
                                      //                                                             vihicalCancelRideApiController
                                      //                                                                 .vihicalcancelapi(
                                      //                                                               uid: useridgloable.toString(),
                                      //                                                               lat: lathomecurrent.toString(),
                                      //                                                               lon: longhomecurrent.toString(),
                                      //                                                               cancel_id: cancel_id.toString(),
                                      //                                                               request_id: request_id.toString(),
                                      //                                                             )
                                      //                                                                 .then((value) {
                                      //                                                               socket.emit('Vehicle_Ride_Cancel', {
                                      //                                                                 'uid': "$useridgloable",
                                      //                                                                 'driverid': value["driverid"],
                                      //                                                               });
                                      //                                                               Get.close(2);
                                      //                                                             });
                                      //                                                           },
                                      //                                                           context: context,
                                      //                                                           txt1: "Cancel My Ride",
                                      //                                                         ),

                                      //                                                         const SizedBox(height: 30),
                                      //                                                       ],
                                      //                                                     ),
                                      //                                                   ),
                                      //                                                 ),
                                      //                                               ),

                                      //                                               /// Close Button (floating)
                                      //                                               Positioned(
                                      //                                                 top:
                                      //                                                     -50,
                                      //                                                 right:
                                      //                                                     5,
                                      //                                                 child:
                                      //                                                     InkWell(
                                      //                                                   onTap: () =>
                                      //                                                       safeBack(),
                                      //                                                   child:
                                      //                                                       Container(
                                      //                                                     height:
                                      //                                                         40,
                                      //                                                     width:
                                      //                                                         40,
                                      //                                                     decoration:
                                      //                                                         BoxDecoration(
                                      //                                                       color: notifier.containercolore,
                                      //                                                       shape: BoxShape.circle,
                                      //                                                       boxShadow: [
                                      //                                                         BoxShadow(
                                      //                                                           color: Colors.black12,
                                      //                                                           blurRadius: 6,
                                      //                                                           offset: const Offset(0, 2),
                                      //                                                         ),
                                      //                                                       ],
                                      //                                                     ),
                                      //                                                     child:
                                      //                                                         Center(
                                      //                                                       child: Image.asset(
                                      //                                                         "assets/close.png",
                                      //                                                         height: 20,
                                      //                                                         color: notifier.textColor,
                                      //                                                       ),
                                      //                                                     ),
                                      //                                                   ),
                                      //                                                 ),
                                      //                                               ),
                                      //                                             ],
                                      //                                           );
                                      //                                         },
                                      //                                       ),
                                      //                                     );
                                      //                                   });
                                      //                                 },
                                      //                                 child: ListTile(
                                      //                                   contentPadding:
                                      //                                       EdgeInsets.zero,
                                      //                                   // title: Text("Selected Wrong Pickup Location"),
                                      //                                   title: Text(
                                      //                                     "${cancelRasonRequestApiController.cancelReasonModel!.rideCancelList![index].title}",
                                      //                                     style: GoogleFonts.roboto(
                                      //                                         color: notifier
                                      //                                             .textColor),
                                      //                                   ),
                                      //                                   trailing: Image(
                                      //                                     image: AssetImage(
                                      //                                         "assets/angle-right-small.png"),
                                      //                                     height: 25,
                                      //                                     color: notifier
                                      //                                         .textColor,
                                      //                                   ),
                                      //                                 ),
                                      //                               ),
                                      //                               const Divider(
                                      //                                   color: Colors.grey,
                                      //                                   height: 5),
                                      //                             ],
                                      //                           ),
                                      //                         );
                                      //                       }),
                                      //                 )
                                      //               ],
                                      //             ),
                                      //           ),
                                      //         ),
                                      //         Positioned(
                                      //           top: -50,
                                      //           left: 5,
                                      //           child: InkWell(
                                      //             onTap: () {
                                      //               safeBack();
                                      //             },
                                      //             child: Container(
                                      //                 height: 40,
                                      //                 width: 40,
                                      //                 decoration: BoxDecoration(
                                      //                     color: notifier.containercolore,
                                      //                     shape: BoxShape.circle),
                                      //                 child: Center(
                                      //                     child: Image(
                                      //                   image: AssetImage(
                                      //                       "assets/arrow-left.png"),
                                      //                   height: 20,
                                      //                   color: notifier.textColor,
                                      //                 ))),
                                      //           ),
                                      //         )
                                      //       ],
                                      //     );
                                      //   },
                                      // ));
                                      // // int tip = tipController.selectedTip.value;
                                      // cancelloader = true;
                                      // removeRequest
                                      //     .removeApi(uid: useridgloable.toString())
                                      //     .then(
                                      //   (value) {
                                      //     socket.emit('AcceRemoveOther', {
                                      //       'requestid': request_id,
                                      //       'driverid': vihicalCalculateController
                                      //           .vihicalCalculateModel!.driverId!,
                                      //     });
                                      //     Future.delayed(Duration(microseconds: 500), () {
                                      //       setState(() {
                                      //         setState(() {});
                                      //       });
                                      //     });
                                      //     safeBack();
                                      //     cancelloader = false;
                                      //     Future.delayed(const Duration(seconds: 2), () {
                                      //       socket.close();
                                      //       print('Action performed!');
                                      //     });
                                      //   },
                                      // );

                                      cancelRasonRequestApiController
                                          .cancelreasonApi(
                                        context,
                                        requestId: request_id.isNotEmpty
                                            ? request_id
                                            : null,
                                      );
                                      int selectedReasonIdx = -1;
                                      String selectedCancelIdx = "";
                                      Get.bottomSheet(
                                        isScrollControlled: true,
                                        StatefulBuilder(
                                          builder: (context, setState) {
                                            return Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                Container(
                                                  constraints: BoxConstraints(
                                                    maxHeight:
                                                        MediaQuery.of(context)
                                                                .size
                                                                .height *
                                                            0.85,
                                                  ),
                                                  width: Get.width,
                                                  decoration: BoxDecoration(
                                                    color: notifier
                                                        .containercolore,
                                                    borderRadius:
                                                        const BorderRadius.only(
                                                            topLeft:
                                                                Radius.circular(
                                                                    20),
                                                            topRight:
                                                                Radius.circular(
                                                                    20)),
                                                  ),
                                                  child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 24),
                                                    child:
                                                        SingleChildScrollView(
                                                      physics:
                                                          const BouncingScrollPhysics(),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          const SizedBox(
                                                              height: 14),

                                                          /// Drag handle
                                                          Center(
                                                            child: Container(
                                                              height: 4,
                                                              width: 36,
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: Colors
                                                                    .black
                                                                    .withOpacity(
                                                                        0.15),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            4),
                                                              ),
                                                            ),
                                                          ),

                                                          const SizedBox(
                                                              height: 24),

                                                          /// Title
                                                          Text(
                                                            "Why Do You Want To\nCancel This Ride?"
                                                                .tr,
                                                            textAlign: TextAlign
                                                                .center,
                                                            style: TextStyle(
                                                              fontFamily: AppFonts
                                                                  .fontFamily,
                                                              fontSize: 22,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: notifier
                                                                  .textColor,
                                                              letterSpacing:
                                                                  -0.5,
                                                              height: 1.2,
                                                            ),
                                                          ),

                                                          const SizedBox(
                                                              height: 8),

                                                          /// Subtitle
                                                          Text(
                                                            "Please select a reason for cancellation"
                                                                .tr,
                                                            textAlign: TextAlign
                                                                .center,
                                                            style: TextStyle(
                                                              fontFamily: AppFonts
                                                                  .fontFamily,
                                                              fontSize: 14,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                              color: notifier
                                                                  .textColor
                                                                  .withOpacity(
                                                                      0.5),
                                                              letterSpacing:
                                                                  -0.3,
                                                              height: 1.4,
                                                            ),
                                                          ),

                                                          const SizedBox(
                                                              height: 20),

                                                          /// Cancel reasons list
                                                          GetBuilder<
                                                              CancelRasonRequestApiController>(
                                                            builder:
                                                                (controller) {
                                                              if (controller
                                                                      .isLoading ||
                                                                  controller
                                                                          .cancelReasonModel ==
                                                                      null ||
                                                                  controller
                                                                          .cancelReasonModel!
                                                                          .rideCancelList ==
                                                                      null) {
                                                                return const Padding(
                                                                  padding: EdgeInsets
                                                                      .symmetric(
                                                                          vertical:
                                                                              30),
                                                                  child: Center(
                                                                      child:
                                                                          CircularProgressIndicator()),
                                                                );
                                                              }
                                                              return StatefulBuilder(
                                                                builder: (context,
                                                                    setStateInner) {
                                                                  return ListView
                                                                      .builder(
                                                                    padding:
                                                                        EdgeInsets
                                                                            .zero,
                                                                    shrinkWrap:
                                                                        true,
                                                                    physics:
                                                                        const NeverScrollableScrollPhysics(),
                                                                    itemCount: controller
                                                                        .cancelReasonModel!
                                                                        .rideCancelList!
                                                                        .length,
                                                                    itemBuilder:
                                                                        (context,
                                                                            index) {
                                                                      bool
                                                                          isSelected =
                                                                          selectedReasonIdx ==
                                                                              index;
                                                                      return InkWell(
                                                                        onTap:
                                                                            () {
                                                                          setStateInner(
                                                                              () {
                                                                            selectedReasonIdx =
                                                                                index;
                                                                            selectedCancelIdx =
                                                                                controller.cancelReasonModel!.rideCancelList![index].id.toString();
                                                                          });
                                                                        },
                                                                        child:
                                                                            Padding(
                                                                          padding: const EdgeInsets
                                                                              .symmetric(
                                                                              vertical: 12),
                                                                          child:
                                                                              Row(
                                                                            children: [
                                                                              Expanded(
                                                                                child: Text(
                                                                                  "${controller.cancelReasonModel!.rideCancelList![index].title}",
                                                                                  style: TextStyle(
                                                                                    fontFamily: AppFonts.fontFamily,
                                                                                    color: notifier.textColor,
                                                                                    fontSize: 14,
                                                                                    fontWeight: FontWeight.w400,
                                                                                    height: 1.02,
                                                                                    letterSpacing: -0.55,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                              Container(
                                                                                width: 22,
                                                                                height: 22,
                                                                                decoration: BoxDecoration(
                                                                                  shape: BoxShape.circle,
                                                                                  border: Border.all(
                                                                                    color: isSelected ? theamcolor : Colors.grey[400]!,
                                                                                    width: 2,
                                                                                  ),
                                                                                ),
                                                                                child: isSelected
                                                                                    ? Center(
                                                                                        child: Container(
                                                                                          width: 12,
                                                                                          height: 12,
                                                                                          decoration: BoxDecoration(
                                                                                            shape: BoxShape.circle,
                                                                                            color: theamcolor,
                                                                                          ),
                                                                                        ),
                                                                                      )
                                                                                    : null,
                                                                              ),
                                                                            ],
                                                                          ),
                                                                        ),
                                                                      );
                                                                    },
                                                                  );
                                                                },
                                                              );
                                                            },
                                                          ),

                                                          const SizedBox(
                                                              height: 20),

                                                          SafeArea(
                                                            top: false,
                                                            bottom: true,
                                                            child: Column(
                                                              children: [
                                                                /// Cancel Ride Button
                                                                StatefulBuilder(
                                                                  builder: (ctx,
                                                                      setLocalState) {
                                                                    return SizedBox(
                                                                      width: double
                                                                          .infinity,
                                                                      height:
                                                                          52,
                                                                      child:
                                                                          ElevatedButton(
                                                                        onPressed: cancelloader
                                                                            ? null
                                                                            : () {
                                                                                if (selectedCancelIdx.isEmpty) {
                                                                                  showAppToast("Please select a reason for cancellation".tr);
                                                                                  return;
                                                                                }
                                                                                setLocalState(() => cancelloader = true);
                                                                                socket.off('acceptvehrequest$useridgloable');
                                                                                removeRequest.removeApi(uid: useridgloable.toString()).then((value) {
                                                                                  socket.emit('AcceRemoveOther', {
                                                                                    'requestid': request_id,
                                                                                    'driverid': vihicalCalculateController.vihicalCalculateModel?.driverId,
                                                                                  });
                                                                                  try {
                                                                                    Get.find<UpcomingRequestController>().allRequestDataModelupcoming.value = null;
                                                                                  } catch (_) {}
                                                                                  cancelloader = false;
                                                                                  resetSocketState();
                                                                                  // Close cancel-reason sheet, then finding-drivers sheet
                                                                                  safeBack();
                                                                                  safeBack();
                                                                                });
                                                                              },
                                                                        style: ElevatedButton
                                                                            .styleFrom(
                                                                          elevation:
                                                                              0,
                                                                          backgroundColor:
                                                                              theamcolor,
                                                                          shape:
                                                                              RoundedRectangleBorder(
                                                                            borderRadius:
                                                                                BorderRadius.circular(14),
                                                                          ),
                                                                        ),
                                                                        child: cancelloader
                                                                            ? SizedBox(
                                                                                width: 20,
                                                                                height: 20,
                                                                                child: CircularProgressIndicator(
                                                                                  strokeWidth: 2.5,
                                                                                  color: Colors.black,
                                                                                ),
                                                                              )
                                                                            : Text(
                                                                                "Cancel Ride",
                                                                                style: TextStyle(
                                                                                  fontFamily: AppFonts.fontFamily,
                                                                                  fontSize: 16,
                                                                                  fontWeight: FontWeight.w700,
                                                                                  color: Colors.black,
                                                                                  letterSpacing: -0.3,
                                                                                ),
                                                                              ),
                                                                      ),
                                                                    );
                                                                  },
                                                                ),

                                                                const SizedBox(
                                                                    height: 12),

                                                                /// Keep Searching Button
                                                                InkWell(
                                                                  onTap: () =>
                                                                      safeBack(),
                                                                  child:
                                                                      Container(
                                                                    width: double
                                                                        .infinity,
                                                                    height: 52,
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              14),
                                                                      border:
                                                                          Border
                                                                              .all(
                                                                        color: Colors
                                                                            .grey[300]!,
                                                                        width:
                                                                            1,
                                                                      ),
                                                                    ),
                                                                    child:
                                                                        Center(
                                                                      child:
                                                                          Text(
                                                                        "Keep Searching",
                                                                        style:
                                                                            TextStyle(
                                                                          fontFamily:
                                                                              AppFonts.fontFamily,
                                                                          fontSize:
                                                                              16,
                                                                          fontWeight:
                                                                              FontWeight.w600,
                                                                          color:
                                                                              notifier.textColor,
                                                                          letterSpacing:
                                                                              -0.3,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),

                                                                const SizedBox(
                                                                    height: 28),
                                                              ],
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 64),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),

                                                /// Floating Close Button
                                                Positioned(
                                                  top: -45,
                                                  right: 10,
                                                  child: InkWell(
                                                    onTap: () => safeBack(),
                                                    child: Container(
                                                      height: 40,
                                                      width: 40,
                                                      decoration: BoxDecoration(
                                                        color: notifier
                                                            .containercolore,
                                                        shape: BoxShape.circle,
                                                        boxShadow: const [
                                                          BoxShadow(
                                                            color:
                                                                Colors.black12,
                                                            blurRadius: 5,
                                                            offset:
                                                                Offset(0, 2),
                                                          ),
                                                        ],
                                                      ),
                                                      child: Center(
                                                        child: Icon(
                                                          Icons.close,
                                                          color: notifier
                                                              .textColor,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: notifier.isDark
                                    ? Colors.white.withOpacity(0.06)
                                    : Colors.grey.shade100,
                                foregroundColor: notifier.textColor,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: notifier.isDark
                                        ? Colors.white.withOpacity(0.08)
                                        : Colors.grey.shade200,
                                  ),
                                ),
                              ),
                              child: cancelloader
                                  ? const PleaseWaitWidget(
                                      textColor: Colors.black87)
                                  : Text(
                                      locked ? "Please wait…" : "Cancel Ride",
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: locked
                                            ? notifier.textColor
                                                .withOpacity(0.35)
                                            : notifier.textColor
                                                .withOpacity(0.7),
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 62),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

Widget _buildTotalFareRow(double totalPrice) {
  return Row(
    children: [
      Text("Total Fare",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            color: notifier.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
            height: 1.02,
            letterSpacing: -0.55,
          )),
      const Spacer(),
      Text(
        "$globalcurrency $totalPrice",
        style: TextStyle(
          fontFamily: AppFonts.fontFamily,
          color: notifier.textColor,
          fontWeight: FontWeight.bold,
          fontSize: 16,
          height: 1.02,
          letterSpacing: -0.55,
        ),
      ),
    ],
  );
}

int _parseFare(dynamic value) {
  if (value == null) return 0;
  try {
    if (value is int) return value;
    if (value is double) return value.toInt();
    final s = value.toString().trim();
    return s.isEmpty ? 0 : int.parse(s);
  } catch (_) {
    return 0;
  }
}

/// A small dot that pulses (fades in/out) to indicate live searching state.
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.25, end: 1.0).animate(_anim),
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// Guards against concurrent tip swaps (e.g. rapid taps or tap while awaiting).
bool _tipSwapInProgress = false;
// 800ms debounce — closes the ~50ms network window before uiLocked arrives.
DateTime? _lastTipTap;

Widget buildFindingDriversPriceChips(void Function(void Function()) setState) {
  final TipController tipController = Get.put(TipController());
  final ResendRequestApiController resendRequestApiController =
      Get.put(ResendRequestApiController());
  final VihicalCalculateController vihicalCalculateController =
      Get.put(VihicalCalculateController());

  final List<int> tipAmounts = [10, 20, 30, 50];

  /// Cancels the current pending request and creates a new one with [newTip].
  /// Returns false and does nothing if a driver was already accepted or another
  /// swap is already in-flight.
  Future<void> swapRequestWithTip(int newTip) async {
    // Guard: block if already swapping
    if (_tipSwapInProgress) return;

    // Guard: if a driver already accepted, do not create a new request
    if (loadertimer) return;

    final addController = Get.find<AddVihicalCalculateController>();
    final oldRequestId = addController.addVihicalCalculateModel?.id;
    final driverIds =
        vihicalCalculateController.vihicalCalculateModel?.driverId;

    if (oldRequestId == null || driverIds == null) return;

    _tipSwapInProgress = true;
    try {
      // 1. Immediately dispatch new request to drivers with updated tip (socket first).
      // Note: no client-side RequestTimeOut emit here — the HTTP
      // timeout_vehicle_request call below handles driver notification
      // server-side, and emitting here was a duplicate no-op.
      socket.emit('vehiclerequest', {
        'requestid': oldRequestId,
        'driverid': driverIds,
        'c_id': useridgloable,
        'tip': newTip,
      });

      // 2. Cancel old request on backend (API handles driver notification)
      await Get.find<TimeoutRequestApiController>().timeoutrequestApi(
        uid: useridgloable.toString(),
        request_id: oldRequestId.toString(),
      );

      // 3. After the await, check again — driver may have accepted while we waited
      if (loadertimer) {
        print(
            '[tip-swap] Driver accepted during timeout API call — aborting resend');
        return;
      }

      // 4. Create new request with updated tip on backend
      await resendRequestApiController.resendrequestApi(
        uid: useridgloable.toString(),
        driverid: driverIds,
        tip: newTip,
      );

      // 5. Reset the search timer so CounterBottomSheet restarts from zero
      await resetSearchTimer(requestId: request_id);
    } catch (e) {
      print('[tip-swap] Error during tip swap: $e');
    } finally {
      _tipSwapInProgress = false;
    }
  }

  return Obx(() {
    // Hide the entire tip widget once a tip has been added
    if (tipController.selectedTip.value > 0) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tip section
        Text(
          "Add a tip to get faster pickup",
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: notifier.textColor,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: tipAmounts.map((amount) {
            return Expanded(
              child: Obx(() {
              bool isSelected = tipController.selectedTip.value == amount;
              final bool locked = uiLocked.value || _tipSwapInProgress;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Opacity(
                  opacity: locked ? 0.4 : 1.0,
                  child: GestureDetector(
                    onTap: () async {
                      // Block taps while a swap is in progress
                      if (_tipSwapInProgress) return;
                      // Block taps if driver already accepted
                      if (loadertimer) return;
                      // Block while backend lock is active
                      if (uiLocked.value) return;
                      // 800ms debounce — covers network round-trip before lock arrives
                      final now = DateTime.now();
                      if (_lastTipTap != null &&
                          now.difference(_lastTipTap!).inMilliseconds < 800) {
                        return;
                      }
                      _lastTipTap = now;

                      if (isSelected) {
                        // Deselect — remove tip
                        tipController.selectTip(0);
                        setState(() => tipPrice = 0);
                        if (vihicalCalculateController
                                .vihicalCalculateModel?.driverId !=
                            null) {
                          await swapRequestWithTip(0);
                        }
                      } else {
                        // Select new tip amount
                        tipController.selectTip(amount);
                        setState(() => tipPrice = amount.toDouble());
                        if (vihicalCalculateController
                                .vihicalCalculateModel?.driverId !=
                            null) {
                          await swapRequestWithTip(amount);
                        }
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 62,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFF6C945)
                            : notifier.isDark
                                ? Colors.white.withOpacity(0.06)
                                : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFF6C945)
                              : notifier.isDark
                                  ? Colors.white.withOpacity(0.08)
                                  : Colors.grey.shade200,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        '+$globalcurrency$amount',
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.black87
                              : Colors.grey.shade600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        // Show selected tip amount
        Obx(() {
          if (tipController.selectedTip.value > 0) {
            return Center(
              child: Text(
                "✓  $globalcurrency${tipController.selectedTip.value} tip added",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFF6C945),
                  letterSpacing: -0.2,
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }),
      ],
    );
  });
}

Widget _buildTipButton(
    BuildContext context, int amount, String uid, VoidCallback onTap) {
  final TipController tipController = Get.find();

  return Obx(() {
    bool isSelected = tipController.selectedTip.value == amount;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue[100]
              : Color(0xFF2A59FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(8.0),
          border: isSelected
              ? Border.all(color: Colors.blue[700]!, width: 1.5)
              : null,
        ),
        child: Text(
          '₹$amount',
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 15.0,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.blue[700] : Colors.grey[700],
            height: 1.02,
            letterSpacing: -0.55,
          ),
        ),
      ),
    );
  });
}

Future commonbottomsheetcancelflow(
    {required context, bool bookingType = false}) {
  CancelRasonRequestApiController cancelRasonRequestApiController =
      Get.put(CancelRasonRequestApiController());
  VihicalCancelRideApiController vihicalCancelRideApiController =
      Get.put(VihicalCancelRideApiController());
  VihicalMidtripCancelApiController vihicalMidtripCancelApiController =
      Get.put(VihicalMidtripCancelApiController());
  cancelRasonRequestApiController.cancelreasonApi(
    context,
    requestId: request_id.isNotEmpty ? request_id : null,
  );
  String cancel_id = "";
  // late IO.Socket socket;
  //
  // socket = IO.io(Config.imageurl,<String,dynamic>{
  //   'autoConnect': false,
  //   'transports': ['websocket'],
  // });
  socket.connect();

  return Get.bottomSheet(isScrollControlled: true, StatefulBuilder(
    builder: (context, setState) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            // height: 800,
            // width: Get.width,
            decoration: BoxDecoration(
              color: notifier.background,
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(15), topRight: Radius.circular(15)),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: 15, right: 15),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    height: 10,
                  ),
                  Center(
                    child: Container(
                      height: 5,
                      width: 50,
                      decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Image(
                      image: NetworkImage("$vihicalimage"),
                      height: 40,
                    ),
                    title: Text(
                      "Traveling by",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        color: notifier.textColor,
                        height: 1.02,
                        letterSpacing: -0.55,
                      ),
                    ),
                    subtitle: Text(
                      "$vihicalname ride",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        color: notifier.textColor,
                        fontWeight: FontWeight.bold,
                        height: 1.02,
                        letterSpacing: -0.55,
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  loadertimer == true
                      ? const SizedBox()
                      : const CounterBottomSheet(),
                  const SizedBox(
                    height: 20,
                  ),
                  Text(
                    "Location Details",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: notifier.textColor,
                      height: 1.02,
                      letterSpacing: -0.55,
                    ),
                  ),
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 1,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                    top: 16, bottom: 20, left: 0),
                                child: Column(
                                  children: [
                                    Container(
                                      height: 15,
                                      width: 15,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.green, width: 4),
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 4,
                                    ),
                                    Container(
                                      height: 10,
                                      width: 3,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.withOpacity(0.4),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 4,
                                    ),
                                    Container(
                                      height: 10,
                                      width: 3,
                                      decoration: BoxDecoration(
                                          color: Colors.grey.withOpacity(0.4),
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                    ),
                                    const SizedBox(
                                      height: 4,
                                    ),
                                    textfieldlist.isNotEmpty
                                        ? const SizedBox()
                                        : Container(
                                            height: 10,
                                            width: 3,
                                            decoration: BoxDecoration(
                                                color: Colors.grey
                                                    .withOpacity(0.4),
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                          ),
                                    const SizedBox(
                                      height: 4,
                                    ),
                                    Container(
                                      height: 15,
                                      width: 15,
                                      decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: Colors.red, width: 4)),
                                    ),
                                    const SizedBox(
                                      height: 4,
                                    ),
                                    textfieldlist.isEmpty
                                        ? const SizedBox()
                                        : Container(
                                            height: 10,
                                            width: 3,
                                            decoration: BoxDecoration(
                                                color: Colors.grey
                                                    .withOpacity(0.4),
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                          ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 12,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Transform.translate(
                                      offset: picktitle == ""
                                          ? const Offset(0, 0)
                                          : const Offset(0, -10),
                                      child: ListTile(
                                        // isThreeLine: true,
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          "${picktitle == "" ? addresspickup : picktitle}",
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            color: notifier.textColor,
                                            height: 1.02,
                                            letterSpacing: -0.55,
                                          ),
                                        ),
                                        subtitle: Text(
                                          picksubtitle,
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            color: Colors.grey,
                                            height: 1.02,
                                            letterSpacing: -0.55,
                                          ),
                                          maxLines: 1,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 5,
                                    ),
                                    Transform.translate(
                                      offset: const Offset(0, -30),
                                      child: ListTile(
                                        // isThreeLine: true,
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          droptitle,
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            color: notifier.textColor,
                                            height: 1.02,
                                            letterSpacing: -0.55,
                                          ),
                                        ),
                                        subtitle: Text(
                                          dropsubtitle,
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            color: Colors.grey,
                                            height: 1.02,
                                            letterSpacing: -0.55,
                                          ),
                                          maxLines: 2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        height: 20,
                      ),
                      textfieldlist.isEmpty
                          ? const SizedBox()
                          : Transform.translate(
                              offset: const Offset(0, -40),
                              child: ListView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: textfieldlist.length,
                                itemBuilder: (context, index) {
                                  return Row(
                                    children: [
                                      Expanded(
                                        flex: 1,
                                        child: ListView.builder(
                                          padding: EdgeInsets.zero,
                                          clipBehavior: Clip.none,
                                          shrinkWrap: true,
                                          itemCount: 1,
                                          itemBuilder: (context, index) {
                                            return Transform.translate(
                                              offset: const Offset(-5, -25),
                                              child: Column(
                                                children: [
                                                  // const SizedBox(height: 4,),
                                                  Container(
                                                    height: 10,
                                                    width: 3,
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey
                                                          .withOpacity(0.4),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    height: 4,
                                                  ),
                                                  Container(
                                                    height: 10,
                                                    width: 3,
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey
                                                          .withOpacity(0.4),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    height: 4,
                                                  ),
                                                  Container(
                                                    height: 15,
                                                    width: 15,
                                                    decoration: BoxDecoration(
                                                        color: Colors.white,
                                                        shape: BoxShape.circle,
                                                        border: Border.all(
                                                            color: Colors.red,
                                                            width: 4)),
                                                  ),
                                                  const SizedBox(
                                                    height: 4,
                                                  ),
                                                  Container(
                                                    height: 10,
                                                    width: 3,
                                                    decoration: BoxDecoration(
                                                        color: Colors.grey
                                                            .withOpacity(0.4),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10)),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      Expanded(
                                        flex: 9,
                                        child: Transform.translate(
                                          offset: const Offset(0, -15),
                                          child: Column(
                                            children: [
                                              // Transform.translate(
                                              //   offset: const Offset(0, -7),
                                              //   child: Text("${droptitlelist[index]["title"]}"),
                                              // ),
                                              // const SizedBox(height: 5,),
                                              ListTile(
                                                // isThreeLine: true,
                                                contentPadding: EdgeInsets.zero,
                                                title: Text(
                                                  "${droptitlelist[index]["title"]}",
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    color: notifier.textColor,
                                                    height: 1.02,
                                                    letterSpacing: -0.55,
                                                  ),
                                                ),
                                                subtitle: Text(
                                                  "${droptitlelist[index]["subt"]}",
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    color: Colors.grey,
                                                    height: 1.02,
                                                    letterSpacing: -0.55,
                                                  ),
                                                  maxLines: 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                      driveridloader == true
                          ? Transform.translate(
                              offset: const Offset(0, -40),
                              child: ListView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: droptitlelist.length,
                                itemBuilder: (context, index) {
                                  return Row(
                                    children: [
                                      Expanded(
                                        flex: 1,
                                        child: ListView.builder(
                                          padding: EdgeInsets.zero,
                                          clipBehavior: Clip.none,
                                          shrinkWrap: true,
                                          itemCount: 1,
                                          itemBuilder: (context, index) {
                                            return Transform.translate(
                                              offset: const Offset(-5, -25),
                                              child: Column(
                                                children: [
                                                  // const SizedBox(height: 4,),
                                                  Container(
                                                    height: 10,
                                                    width: 3,
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey
                                                          .withOpacity(0.4),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    height: 4,
                                                  ),
                                                  Container(
                                                    height: 10,
                                                    width: 3,
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey
                                                          .withOpacity(0.4),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    height: 4,
                                                  ),
                                                  Container(
                                                    height: 15,
                                                    width: 15,
                                                    decoration: BoxDecoration(
                                                        color: Colors.white,
                                                        shape: BoxShape.circle,
                                                        border: Border.all(
                                                            color: Colors.red,
                                                            width: 4)),
                                                  ),
                                                  const SizedBox(
                                                    height: 4,
                                                  ),
                                                  Container(
                                                    height: 10,
                                                    width: 3,
                                                    decoration: BoxDecoration(
                                                        color: Colors.grey
                                                            .withOpacity(0.4),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10)),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      Expanded(
                                        flex: 9,
                                        child: Transform.translate(
                                          offset: const Offset(0, -15),
                                          child: Column(
                                            children: [
                                              // Transform.translate(
                                              //   offset: const Offset(0, -7),
                                              //   child: Text("${droptitlelist[index]["title"]}"),
                                              // ),
                                              // const SizedBox(height: 5,),
                                              ListTile(
                                                // isThreeLine: true,
                                                contentPadding: EdgeInsets.zero,
                                                title: Text(
                                                  "${droptitlelist[index]["title"]}",
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    color: notifier.textColor,
                                                    height: 1.02,
                                                    letterSpacing: -0.55,
                                                  ),
                                                ),
                                                subtitle: Text(
                                                  "${droptitlelist[index]["subt"]}",
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    color: Colors.grey,
                                                    height: 1.02,
                                                    letterSpacing: -0.55,
                                                  ),
                                                  maxLines: 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            )
                          : SizedBox(),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (tipPrice != 0.0)
                    Row(
                      children: [
                        Text("Tip",
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              color: notifier.textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              height: 1.02,
                              letterSpacing: -0.55,
                            )),
                        const Spacer(),
                        Text(
                          "$globalcurrency $tipPrice ",
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            height: 1.02,
                            letterSpacing: -0.55,
                          ),
                        )
                      ],
                    ),
                  if (tipPrice != 0.0)
                    SizedBox(
                      height: 8,
                    ),
                  Row(
                    children: [
                      Text(
                        "Total Fare",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          color: notifier.textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          height: 1.02,
                          letterSpacing: -0.55,
                        ),
                      ),
                      const Spacer(),
                      if (bookingType == false)
                        Text(
                          "$globalcurrency ${vihicalrice + tipPrice} ",
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            color: notifier.textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            height: 1.02,
                            letterSpacing: -0.55,
                          ),
                        ),
                      if (bookingType == true)
                        Text(
                          "$globalcurrency ${parcelPrice + parcelTipPrice} ",
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            color: notifier.textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            height: 1.02,
                            letterSpacing: -0.55,
                          ),
                        )
                    ],
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Text(
                    "Paying via $paymentname",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      color: Colors.grey,
                      fontSize: 14,
                      height: 1.02,
                      letterSpacing: -0.55,
                    ),
                  ),
                  // const Spacer(),
                  // const SizedBox(height: 40,),
                  const SizedBox(
                    height: 10,
                  ),
                  CommonOutLineButton(
                          bordercolore: theamcolor,
                          clore: theamcolor,
                          onPressed1: () {
                            safeBack();
                            Get.bottomSheet(isScrollControlled: true,
                                StatefulBuilder(
                              builder: (context, setState) {
                                int selectedReasonIndex = -1;
                                bool isCancelling = false;
                                return Container(
                                  height:
                                      MediaQuery.of(context).size.height * 0.7,
                                  width: Get.width,
                                  decoration: BoxDecoration(
                                    color: notifier.containercolore,
                                    borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(20),
                                        topRight: Radius.circular(20)),
                                  ),
                                  child: Column(
                                    children: [
                                      // Content section
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const SizedBox(height: 24),
                                              // Title
                                              Text(
                                                "Why Do You Want To\nCancel A Ride",
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  color: notifier.textColor,
                                                  fontSize: 24,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.2,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              // Route info
                                              Row(
                                                children: [
                                                  Icon(Icons.location_on,
                                                      color: theamcolor,
                                                      size: 14),
                                                  const SizedBox(width: 4),
                                                  Expanded(
                                                    child: Text(
                                                      "${picktitle == "" ? addresspickup : picktitle} – ${droptitle}",
                                                      style: TextStyle(
                                                        fontFamily:
                                                            AppFonts.fontFamily,
                                                        color: Colors.grey[600],
                                                        fontSize: 12,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              // Distance and time
                                              Row(
                                                children: [
                                                  Icon(Icons.circle,
                                                      size: 4,
                                                      color: Colors.grey[400]),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    "${totalkm.toStringAsFixed(1)} km",
                                                    style: TextStyle(
                                                      fontFamily:
                                                          AppFonts.fontFamily,
                                                      color: Colors.grey[500],
                                                      fontSize: 11,
                                                      height: 1.02,
                                                      letterSpacing: -0.55,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text("•",
                                                      style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          color:
                                                              Colors.grey[400],
                                                          fontSize: 11,
                                                          height: 1.02,
                                                          letterSpacing:
                                                              -0.55)),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    "${tot_time} min",
                                                    style: TextStyle(
                                                      fontFamily:
                                                          AppFonts.fontFamily,
                                                      color: Colors.grey[500],
                                                      fontSize: 11,
                                                      height: 1.02,
                                                      letterSpacing: -0.55,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 20),
                                              if (statusridestart == "5") ...[
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(12),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                        0xFFFFF8E1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    border: Border.all(
                                                        color: const Color(
                                                            0xFFE7BA34)),
                                                  ),
                                                  child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const Icon(
                                                          Icons.info_outline,
                                                          color: Color(
                                                              0xFFE7BA34),
                                                          size: 18),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Text(
                                                          "Your ride has started. You'll only be charged for the distance covered so far.",
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            color: notifier
                                                                .textColor,
                                                            fontSize: 12,
                                                            height: 1.3,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 16),
                                              ],
                                              // Cancel reasons list with radio buttons
                                              Flexible(
                                                child: StatefulBuilder(
                                                  builder:
                                                      (context, setStateInner) {
                                                    return ListView.builder(
                                                      padding: EdgeInsets.zero,
                                                      shrinkWrap: true,
                                                      physics:
                                                          const NeverScrollableScrollPhysics(),
                                                      itemCount:
                                                          cancelRasonRequestApiController
                                                              .cancelReasonModel!
                                                              .rideCancelList!
                                                              .length,
                                                      itemBuilder:
                                                          (BuildContext context,
                                                              int index) {
                                                        bool isSelected =
                                                            selectedReasonIndex ==
                                                                index;
                                                        return InkWell(
                                                          onTap: () {
                                                            setStateInner(() {
                                                              selectedReasonIndex =
                                                                  index;
                                                              cancel_id = cancelRasonRequestApiController
                                                                  .cancelReasonModel!
                                                                  .rideCancelList![
                                                                      index]
                                                                  .id
                                                                  .toString();
                                                            });
                                                          },
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                                    vertical:
                                                                        12),
                                                            child: Row(
                                                              children: [
                                                                Expanded(
                                                                  child: Text(
                                                                    "${cancelRasonRequestApiController.cancelReasonModel!.rideCancelList![index].title}",
                                                                    style: TextStyle(
                                                                        fontFamily:
                                                                            AppFonts
                                                                                .fontFamily,
                                                                        color: notifier
                                                                            .textColor,
                                                                        fontSize:
                                                                            14,
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .w400,
                                                                        height:
                                                                            1.02,
                                                                        letterSpacing:
                                                                            -0.55),
                                                                  ),
                                                                ),
                                                                Container(
                                                                  width: 22,
                                                                  height: 22,
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    shape: BoxShape
                                                                        .circle,
                                                                    border:
                                                                        Border
                                                                            .all(
                                                                      color: isSelected
                                                                          ? theamcolor
                                                                          : Colors
                                                                              .grey[400]!,
                                                                      width: 2,
                                                                    ),
                                                                  ),
                                                                  child: isSelected
                                                                      ? Center(
                                                                          child:
                                                                              Container(
                                                                            width:
                                                                                12,
                                                                            height:
                                                                                12,
                                                                            decoration:
                                                                                BoxDecoration(
                                                                              shape: BoxShape.circle,
                                                                              color: theamcolor,
                                                                            ),
                                                                          ),
                                                                        )
                                                                      : null,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    );
                                                  },
                                                ),
                                              ),
                                              // Bottom buttons
                                              const SizedBox(height: 0),
                                              // Cancel Ride Button - Yellow filled
                                              SizedBox(
                                                width: double.infinity,
                                                height: 52,
                                                child: ElevatedButton(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    elevation: 0,
                                                    backgroundColor: theamcolor,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                  ),
                                                  onPressed: isCancelling
                                                      ? null
                                                      : () {
                                                          if (cancel_id
                                                              .isEmpty) {
                                                            return;
                                                          }
                                                          setState(() =>
                                                              isCancelling =
                                                                  true);

                                                          // Ride already started: backend recomputes
                                                          // partial fare and pushes the customer into
                                                          // the regular payment screen via
                                                          // Vehicle_Ride_Start_End. No driver-cancel
                                                          // socket emit needed — the driver gets a
                                                          // dedicated Vehicle_Ride_Cancel_MidTrip event.
                                                          if (statusridestart ==
                                                              "5") {
                                                            vihicalMidtripCancelApiController
                                                                .midtripCancelApi(
                                                              uid: useridgloable
                                                                  .toString(),
                                                              lat: lathomecurrent
                                                                  .toString(),
                                                              lon: longhomecurrent
                                                                  .toString(),
                                                              cancel_id: cancel_id
                                                                  .toString(),
                                                              request_id:
                                                                  request_id
                                                                      .toString(),
                                                            )
                                                                .then((value) {
                                                              safeBack();
                                                              safeBack();
                                                            });
                                                            return;
                                                          }

                                                          vihicalCancelRideApiController
                                                              .vihicalcancelapi(
                                                            uid: useridgloable
                                                                .toString(),
                                                            lat: lathomecurrent
                                                                .toString(),
                                                            lon: longhomecurrent
                                                                .toString(),
                                                            cancel_id: cancel_id
                                                                .toString(),
                                                            request_id:
                                                                request_id
                                                                    .toString(),
                                                          )
                                                              .then((value) {
                                                            // Remove accept listener so it doesn't navigate after cancel
                                                            socket.off(
                                                                'acceptvehrequest$useridgloable');
                                                            // Clear upcoming data so home screen stops showing the cancelled ride
                                                            try {
                                                              Get.find<
                                                                      UpcomingRequestController>()
                                                                  .allRequestDataModelupcoming
                                                                  .value = null;
                                                            } catch (_) {}
                                                            socket.emit(
                                                                'Vehicle_Ride_Cancel',
                                                                {
                                                                  'uid':
                                                                      "$useridgloable",
                                                                  'driverid':
                                                                      value[
                                                                          "driverid"],
                                                                });
                                                            resetSocketState();
                                                            // Close "No Rides Found" sheet, then finding-drivers sheet
                                                            safeBack();
                                                            safeBack();
                                                          });
                                                        },
                                                  child: isCancelling
                                                      ? const SizedBox(
                                                          width: 20,
                                                          height: 20,
                                                          child:
                                                              CircularProgressIndicator(
                                                            strokeWidth: 2.5,
                                                            color: Colors.black,
                                                          ),
                                                        )
                                                      : Text(
                                                          "Cancel Ride",
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: Colors.black,
                                                            height: 1.02,
                                                            letterSpacing:
                                                                -0.55,
                                                          ),
                                                        ),
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              // Continue Ride Button - Outlined
                                              InkWell(
                                                onTap: () {
                                                  safeBack();
                                                },
                                                child: Container(
                                                  width: double.infinity,
                                                  height: 52,
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                    border: Border.all(
                                                        color:
                                                            Colors.grey[300]!,
                                                        width: 1),
                                                  ),
                                                  child: Center(
                                                    child: Text(
                                                      "Continue Ride",
                                                      style: TextStyle(
                                                        fontFamily:
                                                            AppFonts.fontFamily,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            notifier.textColor,
                                                        height: 1.02,
                                                        letterSpacing: -0.55,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 20),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ));
                          },
                          context: context,
                          txt1: "Cancel Ride"),
                  const SizedBox(
                    height: 10,
                  ),
                  CommonButton(
                      containcolore: theamcolor,
                      onPressed1: () {
                        safeBack();
                      },
                      context: context,
                      txt1: "Back"),
                  const SizedBox(
                    height: 10,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: -50,
            left: 5,
            child: InkWell(
              onTap: () {
                safeBack();
              },
              child: Container(
                  height: 40,
                  width: 40,
                  decoration: BoxDecoration(
                      color: notifier.background, shape: BoxShape.circle),
                  child: Center(
                      child: Image(
                    image: AssetImage("assets/arrow-left.png"),
                    height: 20,
                    color: notifier.textColor,
                  ))),
            ),
          )
        ],
      );
    },
  ));
}

String drivername = "";
String drivervihicalnumber = "";
String driverlanguage = "";
String driverrating = "";
String driverimage = "";
String drivercountrycode = "";
String driverphonenumber = "";

String statusridestart = "";
String totaldropmint = "";
String totaldrophour = "";
String totaldropsecound = "";
double livelat = 0.00;
double livelong = 0.00;
String imagenetwork = "";
double tRate = 1.0;

num total = 0.00;
num finaltotal = 0.00;
num coupontotal = 0.00;
num additionaltotal = 0.00;
num whthercharge = 0.00;
num platformfee = 0.00;
num additionaltime = 0.00;
num rideGstAmount = 0.00;
num rideGstPercent = 0.00;
num userPlatformGstAmount = 0.00;
num userPlatformGstPercent = 0.00;

num cashId = 0;

// List<int> drive_id_list = [];

List<PointLatLng> droppointstartscreen = [];
List listdrop = [];

/// True while DriverDetailScreen is on the navigator stack.
/// Prevents duplicate pushes from bg-resume or multiple socket events.
bool isDriverDetailScreenOpen = false;

class GlobalDriverAcceptClass extends GetxController implements GetxService {
  driverdetailfunction(
      {required String d_id,
      required String request_id,
      required context,
      required double lat,
      required double long,
      bool skipGetBack = false,
      bool noRetry = false,
      String? uid}) {
    print("object@@@@@@@1");
    // Set global driver_id from the passed d_id parameter
    driver_id = d_id;
    print("driver_id set to: $driver_id");
    // print("firt time +++:-- $driver_id");
    // print("secound time +++:-- ${driver_id.toString()}");
    // VihicalCalculateController vihicalCalculateController =
    //     Get.put(VihicalCalculateController());
    // AddVihicalCalculateController addVihicalCalculateController =
    //     Get.put(AddVihicalCalculateController());
    VihicalDriverDetailApiController vihicalDriverDetailApiController =
        Get.put(VihicalDriverDetailApiController());
    otpstatus = false;

    // late IO.Socket socket;
    //
    // socket = IO.io(Config.imageurl,<String,dynamic>{
    //   'autoConnect': false,
    //   'transports': ['websocket'],
    // });

    // Reconnect socket if not already connected
    if (!socket.connected) {
      try {
        socket.connect();
      } catch (_) {}
    }

    // socket.on('Vehicle_Ride_Start_End$useridgloable', (Vehicle_Ride_Start_End) {
    //
    //   print("++++++ /Vehicle_Ride_Start_End/ ++++ :---  $Vehicle_Ride_Start_End");
    //   print("Vehicle_Ride_Start_End is of type: ${Vehicle_Ride_Start_End.runtimeType}");
    //   print("Vehicle_Ride_Start_End keys: ${Vehicle_Ride_Start_End.keys}");
    //   print("++++Vehicle_Ride_Start_End userid+++++: $useridgloable");
    //   print("++++Vehicle_Ride_Start_End gggg +++++: ${Vehicle_Ride_Start_End["uid"].toString()}");
    //   print("++++driver_id gggg +++++: $driver_id");
    //
    //   statusridestart = "";
    //   totaldropmint = "";
    //
    //   if(driver_id == Vehicle_Ride_Start_End["uid"].toString()){
    //     print("SuccessFully1");
    //     statusridestart = Vehicle_Ride_Start_End["status"];
    //     totaldropmint = Vehicle_Ride_Start_End["tot_min"].toString();
    //     totaldrophour = Vehicle_Ride_Start_End["tot_hour"].toString();
    //     print("+++++++totaldropmint++++:-- $totaldropmint");
    //     print("+++++++totaldrophour++++:-- $totaldrophour");
    //     print("++++++++ststus++++:-- $statusridestart");
    //
    //
    //
    //     if(statusridestart == "5"){
    //       print("555555555555555555555555");
    //       droppointstartscreen = [];
    //       listdrop = [];
    //       listdrop = Vehicle_Ride_Start_End["drop_list"];
    //       print("xxxxxxxxx droppointstartscreen xxxxxxxxx$listdrop");
    //       print("xxxxxxxxx listdrop length:- ${listdrop.length}");
    //
    //       for(int i=0; i<listdrop.length; i++){
    //         print("objectMMMMMMMMM:-- ($i)");
    //         droppointstartscreen.add(PointLatLng(double.parse(Vehicle_Ride_Start_End["drop_list"][i]["latitude"]), double.parse(Vehicle_Ride_Start_End["drop_list"][i]["longitude"])));
    //         print("vvvvvvvvv droppointstartscreen vvvvvvvvv:-- $droppointstartscreen");
    //       }
    //       Get.to(const DriverStartrideScreen());
    //       // Navigator.push(context, MaterialPageRoute(builder: (context) => const DriverStartrideScreen(),));
    //
    //     }
    //     else if(statusridestart == "6"){
    //       print("6666666666666666");
    //       droppointstartscreen = [];
    //       listdrop = [];
    //       listdrop = Vehicle_Ride_Start_End["drop_list"];
    //       print("xxxxxxxxx droppointstartscreen xxxxxxxxx$listdrop");
    //       print("xxxxxxxxx listdrop length${listdrop.length}");
    //       for(int i=0; i<listdrop.length; i++){
    //         print("objectHHHHH:-- (${i})");
    //         droppointstartscreen.add(PointLatLng(double.parse(Vehicle_Ride_Start_End["drop_list"][i]["latitude"]), double.parse(Vehicle_Ride_Start_End["drop_list"][i]["longitude"])));
    //         print("vvvvvvvvv droppointstartscreen vvvvvvvvv:-- $droppointstartscreen");
    //       }
    //       // Navigator.push(context, MaterialPageRoute(builder: (context) => const DriverStartrideScreen(),));
    //     }
    //     else if(statusridestart == "7"){
    //       print("7777777777777777");
    //       Get.to(const RideCompletePaymentScreen());
    //       // Navigator.push(context, MaterialPageRoute(builder: (context) => const RideCompletePaymentScreen(),));
    //     }
    //     else{
    //
    //     }
    //
    //   }else{
    //     statusridestart = "";
    //     print("UnSuccessFully1");
    //   }
    //
    // });

    print("object@@@@@@@2");

    // Clear stale listeners before re-adding
    socket.off('Vehicle_Ride_Payment$useridgloable');
    socket.off('Vehicle_Ride_OTP');

    socket.on('Vehicle_Ride_Payment$useridgloable', (Vehicle_Ride_Payment) {
      print("++++++ /Vehicle_Ride_Payment1/ ++++ :---  $Vehicle_Ride_Payment");
      print(
          "Vehicle_Ride_Payment1 is of type: ${Vehicle_Ride_Payment.runtimeType}");
      print("Vehicle_Ride_Payment1 keys: ${Vehicle_Ride_Payment.keys}");
      print(
          "Vehicle_Ride_Payment1 total1........: ${Vehicle_Ride_Payment["ResponseCode"]}");
      print(
          "Vehicle_Ride_Payment1 total1: ${Vehicle_Ride_Payment["price_list"]}");
      print(
          "Vehicle_Ride_Payment1 total3: ${Vehicle_Ride_Payment["price_list"]["tot_price"]}");

      total = Vehicle_Ride_Payment["price_list"]["tot_price"];
      finaltotal = Vehicle_Ride_Payment["price_list"]["final_price"];
      coupontotal = Vehicle_Ride_Payment["price_list"]["coupon_amount"];
      additionaltotal = Vehicle_Ride_Payment["price_list"]["addi_time_price"];
      whthercharge = Vehicle_Ride_Payment["price_list"]["weather_price"];
      platformfee = Vehicle_Ride_Payment["price_list"]["platform_fee"];
      additionaltime = Vehicle_Ride_Payment["price_list"]["addi_time"] ?? 0;
      rideGstAmount = num.tryParse(Vehicle_Ride_Payment["price_list"]
                      ["ride_gst_amount"]
                  ?.toString() ??
              '0') ??
          0;
      rideGstPercent = num.tryParse(Vehicle_Ride_Payment["price_list"]
                      ["ride_gst_percentage"]
                  ?.toString() ??
              '0') ??
          0;
      userPlatformGstAmount = num.tryParse(Vehicle_Ride_Payment["price_list"]
                      ["user_platform_gst_amount"]
                  ?.toString() ??
              '0') ??
          0;
      userPlatformGstPercent = num.tryParse(Vehicle_Ride_Payment["price_list"]
                      ["user_platform_gst_percentage"]
                  ?.toString() ??
              '0') ??
          0;

      // finaltotalsecounde = finaltotal;

      var paymentList = Vehicle_Ride_Payment["payment_data"];
      if (paymentList != null &&
          paymentList is List &&
          paymentList.isNotEmpty) {
        cashId = paymentList[0]['id'] ?? 0;
      } else {
        cashId = 0;
      }

      print("Payment List: ${Vehicle_Ride_Payment["payment"]}");

      print("+++++(total)++++++:---- $total");
      print("+++++(Cash Id)++++++:---- $cashId");
      print("+++++(finaltotal)++++++:---- $finaltotal");
      print("++++++(coupontotal)+++++:---- $coupontotal");
      print("+++++(additionaltotal)++++++:---- $additionaltotal");
      print("+++++(platformfee)++++++:---- $platformfee");
      print("+++++(whthercharge)++++++:---- $whthercharge");
      // print(
      // "+++++(finaltotalsecounde finaltotalsecounde)++++++:---- $finaltotalsecounde");
    });

    socket.on('Vehicle_Ride_OTP', (Vehicle_Ride_OTP) {
      print("++++++ /Vehicle_Ride_OTP/ ++++ :---  $Vehicle_Ride_OTP");
      print("Vehicle_Ride_OTP is of type: ${Vehicle_Ride_OTP.runtimeType}");
      print("Vehicle_Ride_OTP keys: ${Vehicle_Ride_OTP.keys}");
      print("++++userid+++++: $useridgloable");

      print("++++otpstatus+++++:- $otpstatus");

      if (useridgloable.toString() == Vehicle_Ride_OTP["c_id"].toString()) {
        otpstatus = Vehicle_Ride_OTP["status"];
      } else {
        otpstatus = false;
        print("++++nmnmnmnmnmnmnnnmnmn+++++:- ${otpstatus}");
      }
    });

    drivername = "";
    drivervihicalnumber = "";
    driverlanguage = "";
    driverrating = "";
    driverimage = "";

    print("object@@@@@@@3");
    print("object@@@@@@@333 (${driveridloader})");

    // driveridloader == false ? drive_id_list = vihicalCalculateController.vihicalCalculateModel!.driverId! : [];

    print("object@@@@@@@4");

    // Retry up to 3 times with 1.5s delay — server may not have processed the accept yet
    Future<void> fetchAndNavigate(
        {int attempt = 1, String? overrideDId}) async {
      print("object@@@@@@@5 (attempt $attempt)");
      final effectiveDId = overrideDId ?? d_id;
      final effectiveUid = (uid != null && uid.isNotEmpty)
          ? uid
          : useridgloable?.toString() ?? '';
      final value =
          await vihicalDriverDetailApiController.vihicaldriverdetailapi(
              uid: effectiveUid, d_id: effectiveDId, request_id: request_id);

      if (value["Result"] == true) {
        // Offline-cancel detection: if the customer's app was backgrounded
        // when the driver cancelled, the socket Vehicle_Accept_Cancel never
        // arrives. The vehicle_driver_detail endpoint falls through to
        // tbl_order_vehicle and returns the cancelled row (status='4' for a
        // driver cancel after accept, '9' for a request-stage rejection).
        // Detect that here and re-route to the vehicle picker so the user
        // can retry — otherwise the Ride Confirmed popup + DriverDetailScreen
        // would render for a ride that no longer exists.
        final accStatus =
            value["accepted_d_detail"]?["status"]?.toString() ?? "";
        debugPrint(
            '🟠 [CancelRetry] driverdetailfunction: API Result=true status="$accStatus" '
            'reqId=${value["accepted_d_detail"]?["id"]} '
            'dId=${value["accepted_d_detail"]?["d_id"]}');
        if (isCancelledStatus(accStatus)) {
          debugPrint(
              '🟠 [CancelRetry] driverdetailfunction: CANCELLED status detected — '
              'invoking navigateAfterDriverCancel (suppressing popup + DriverDetailScreen push)');
          try {
            Get.find<UpcomingRequestController>()
                .allRequestDataModelupcoming
                .value = null;
          } catch (_) {}
          navigateAfterDriverCancel();
          return;
        }

        driveridloader == false
            ? tot_hour = value["accepted_d_detail"]["tot_hour"].toString()
            : "";
        driveridloader == false
            ? tot_time = (value["accepted_d_detail"]["driver_eta_minutes"] ??
                    value["accepted_d_detail"]["tot_minute"])
                .toString()
            : "";
        timeincressstatus = value["accepted_d_detail"]["status"].toString();
        timervarable = (timeincressstatus == "5");

        livelat = double.tryParse(
                value["accepted_d_detail"]["latitude"]?.toString() ?? '') ??
            0;
        livelong = double.tryParse(
                value["accepted_d_detail"]["longitude"]?.toString() ?? '') ??
            0;
        final mapImg = value["accepted_d_detail"]["map_img"]?.toString() ?? '';
        imagenetwork = Config.fullImageUrl(mapImg.isNotEmpty ? mapImg : null);

        print("-----livelat---:-- $livelat");
        print("-----livelong---:-- $livelong");
        print("-----imagenetwork---:-- $imagenetwork");
        print("-----timeincressstatus---:-- $timeincressstatus");

        if (!skipGetBack) safeBack();

        drivername =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.firstName} ${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.lastName}";
        drivervihicalnumber =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.vehicleNumber}";
        driverlanguage =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.language}";
        driverrating =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.rating}";
        driverimage =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.profileImage}";
        drivercountrycode =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.primaryCcode}";
        driverphonenumber =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.primaryPhoneNo}";

        if (isDriverDetailScreenOpen) {
          print("DriverDetailScreen already open — skipping push");
          return;
        }
        isDriverDetailScreenOpen = true;
        final navContext = Get.context ?? context;
        if (skipGetBack) {
          Navigator.of(navContext, rootNavigator: true)
              .push(MaterialPageRoute(
                builder: (_) => DriverDetailScreen(lat: lat, long: long),
              ))
              .then((_) => isDriverDetailScreenOpen = false);
        } else {
          RideConfirmationPopup.show(navContext, onDismiss: () {
            Navigator.of(navContext, rootNavigator: true)
                .push(MaterialPageRoute(
                  builder: (_) => DriverDetailScreen(lat: lat, long: long),
                ))
                .then((_) => isDriverDetailScreenOpen = false);
          });
        }
      } else {
        print("vehicle_driver_detail returned false (attempt $attempt)");

        // If the ride is cancelled, don't retry — go home
        final rideStatus = value["ride_status"]?.toString();
        if (rideStatus == "cancelled") {
          print("Ride is cancelled — going home");
          try {
            Get.find<UpcomingRequestController>().allRequestDataModelupcoming.value = null;
          } catch (_) {}
          Get.offAll(() => BottomNavBarScreen());
          return;
        }

        // Server returns actual_driver_id when there's a mismatch — use it immediately
        final actualDriverId = value["actual_driver_id"]?.toString();
        if (actualDriverId != null &&
            actualDriverId.isNotEmpty &&
            actualDriverId != effectiveDId) {
          print(
              "Server returned actual_driver_id: $actualDriverId — retrying with correct ID");
          await fetchAndNavigate(attempt: attempt, overrideDId: actualDriverId);
          return;
        }
        if (!noRetry && attempt < 3) {
          await Future.delayed(const Duration(milliseconds: 1500));
          await fetchAndNavigate(attempt: attempt + 1);
        } else {
          print("All retries exhausted — going home");
          try {
            Get.find<UpcomingRequestController>().allRequestDataModelupcoming.value = null;
          } catch (_) {}
          Get.offAll(() => BottomNavBarScreen());
        }
      }
    }

    fetchAndNavigate();
  }
}

totalRateUpdate(double rating) {
  tRate = rating;
  // update();
}

Future rateBottomSheet({String? requestId, String? driverId}) {
  DriverReviewDetailApiController driverReviewDetailApiController =
      Get.put(DriverReviewDetailApiController());
  TextEditingController reviewtextcontroller = TextEditingController();
  ReviewDataApiController reviewDataApiController =
      Get.put(ReviewDataApiController());

  // Sync tRate with the visual initialRating so the first submit sends 4
  tRate = 4.0;

  bool isSubmitting = false;
  List reviewid = [];
  String reviewtitle = '';

  reviewDataApiController.reviewdataApi().then(
    (value) {
      print("****11111@@@@@***:--- (${value})");
    },
  );

  return Get.bottomSheet(
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    GetBuilder<ReviewDataApiController>(
      builder: (reviewDataApiController) {
        return reviewDataApiController.isLoading
            ? const Center(
                child: PleaseWaitWidget(textColor: Colors.black87),
              )
            : Container(
                height: Get.height,
                width: Get.width,
                color: Colors.white,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return SafeArea(
                      child: Column(
                        children: [
                          // Dark AppBar matching reference design
                          Container(
                            padding: EdgeInsets.only(
                              top: MediaQuery.of(context).padding.top + 8,
                              bottom: 16,
                              left: 16,
                              right: 16,
                            ),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 50.0),
                              child: Row(
                                children: [
                                  InkWell(
                                    onTap: () {
                                      safeBack();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(8.0),
                                      child: const Icon(
                                        Icons.arrow_back,
                                        color: Colors.black,
                                        size: 25,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      "Rate Your Ride",
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 25,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                        height: 1.02,
                                        letterSpacing: -0.55,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(width: 40),
                                ],
                              ),
                            ),
                          ),
                          // Body Content
                          Expanded(
                            child: SingleChildScrollView(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const SizedBox(height: 32),
                                  // Driver Profile Picture with border
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theamcolor,
                                        width: 3,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: Image.network(
                                        "$driverimage",
                                        height: 80,
                                        width: 80,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Container(
                                            height: 80,
                                            width: 80,
                                            decoration: BoxDecoration(
                                              color: Colors.grey[200],
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.person,
                                                size: 50,
                                                color: Colors.grey[400]),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  // Driver Name
                                  Text(
                                    "$drivername",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                      height: 1.02,
                                      letterSpacing: -0.55,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  // Vehicle Type and Rating
                                  Text(
                                    "$vihicalname  $driverrating",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 14,
                                      color: Colors.grey[500],
                                      height: 1.02,
                                      letterSpacing: -0.55,
                                    ),
                                  ),
                                  const SizedBox(height: 32),
                                  // How was your ride question
                                  Text(
                                    "How was your ride ?",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 30,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1E2A3A),
                                      height: 1.02,
                                      letterSpacing: -0.55,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  // Subtitle
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20),
                                    child: Text(
                                      "Your feedback help us improve the driving experience",
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 13,
                                        color: Colors.grey[500],
                                        height: 1.02,
                                        letterSpacing: -0.55,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  // Star Rating
                                  RatingBar(
                                    initialRating: 4,
                                    direction: Axis.horizontal,
                                    itemCount: 5,
                                    allowHalfRating: false,
                                    ratingWidget: RatingWidget(
                                      full: Icon(
                                        Icons.star_rounded,
                                        color: theamcolor,
                                        size: 40,
                                      ),
                                      half: Icon(
                                        Icons.star_half_rounded,
                                        color: theamcolor,
                                        size: 40,
                                      ),
                                      empty: Icon(
                                        Icons.star_outline_rounded,
                                        color: theamcolor.withOpacity(0.4),
                                        size: 40,
                                      ),
                                    ),
                                    itemPadding: const EdgeInsets.symmetric(
                                        horizontal: 4.0),
                                    onRatingUpdate: (rating) {
                                      setState(() {
                                        totalRateUpdate(rating);
                                        print("---:-- $rating");
                                        print("+++:-- $tRate");
                                      });
                                    },
                                  ),
                                  const SizedBox(height: 32),
                                  // What went well section
                                  Align(
                                    alignment: Alignment.center,
                                    child: Text(
                                      "What went well ?",
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                        height: 1.02,
                                        letterSpacing: -0.55,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  // Tags/Chips
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      for (int a = 0;
                                          a <
                                              reviewDataApiController
                                                  .reviewDataApiModel!
                                                  .reviewList!
                                                  .length;
                                          a++)
                                        Builder(builder: (context) {
                                          bool isSelected = reviewid.contains(
                                              reviewDataApiController
                                                  .reviewDataApiModel!
                                                  .reviewList![a]
                                                  .id);
                                          return InkWell(
                                            borderRadius:
                                                BorderRadius.circular(25),
                                            onTap: () {
                                              setState(() {
                                                reviewtitle =
                                                    reviewDataApiController
                                                        .reviewDataApiModel!
                                                        .reviewList![a]
                                                        .title
                                                        .toString();
                                                if (reviewid.contains(
                                                    reviewDataApiController
                                                        .reviewDataApiModel!
                                                        .reviewList![a]
                                                        .id)) {
                                                  reviewid.remove(
                                                      reviewDataApiController
                                                          .reviewDataApiModel!
                                                          .reviewList![a]
                                                          .id);
                                                } else {
                                                  reviewid.add(
                                                      reviewDataApiController
                                                          .reviewDataApiModel!
                                                          .reviewList![a]
                                                          .id);
                                                }
                                              });
                                            },
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 18,
                                                      vertical: 10),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(25),
                                                border: Border.all(
                                                  color: isSelected
                                                      ? const Color(0xFF1E2A3A)
                                                      : Colors.grey[300]!,
                                                  width: isSelected ? 1.5 : 1,
                                                ),
                                              ),
                                              child: Text(
                                                reviewDataApiController
                                                    .reviewDataApiModel!
                                                    .reviewList![a]
                                                    .title
                                                    .toString(),
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  fontSize: 13,
                                                  color: isSelected
                                                      ? const Color(0xFF1E2A3A)
                                                      : const Color(0xFF1E2A3A),
                                                  fontWeight: isSelected
                                                      ? FontWeight.w500
                                                      : FontWeight.w400,
                                                  height: 1.02,
                                                  letterSpacing: -0.55,
                                                ),
                                              ),
                                            ),
                                          );
                                        })
                                    ],
                                  ),
                                  const SizedBox(height: 25),
                                  // Text Input Field
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: Colors.grey[300]!, width: 1),
                                    ),
                                    child: TextField(
                                      controller: reviewtextcontroller,
                                      maxLines: 8,
                                      decoration: InputDecoration(
                                        hintText:
                                            "Write a complain or suggestion",
                                        hintStyle: TextStyle(
                                          fontFamily: AppFonts.fontFamily,
                                          fontSize: 14,
                                          color: Colors.grey[400],
                                          height: 1.02,
                                          letterSpacing: -0.55,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.all(16),
                                      ),
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 14,
                                        color: const Color(0xFF1E2A3A),
                                        height: 1.02,
                                        letterSpacing: -0.55,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 100),
                                ],
                              ),
                            ),
                          ),
                          // Submit Review Button - Fixed at bottom
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 16),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                            ),
                            child: InkWell(
                              onTap: isSubmitting
                                  ? null
                                  : () async {
                                      setState(() => isSubmitting = true);
                                      await driverReviewDetailApiController
                                          .reviewapi(
                                              def_review: reviewid,
                                              uid: useridgloable.toString(),
                                              d_id: driverId ?? "$driver_id",
                                              review: reviewtextcontroller.text,
                                              tot_star: "$tRate",
                                              request_id: requestId ??
                                                  "$ridecompleterequestid",
                                              context: context);
                                      setState(() => isSubmitting = false);
                                    },
                              child: Container(
                                width: double.infinity,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: theamcolor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: isSubmitting
                                      ? SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor: AlwaysStoppedAnimation(
                                                Colors.black),
                                          ),
                                        )
                                      : Text(
                                          "Submit Review",
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                            height: 1.02,
                                            letterSpacing: -0.55,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
      },
    ),
  );
}

Future<void> showNoRidesAvailableBottomSheet(BuildContext context) {
  VihicalCalculateController vihicalCalculateController =
      Get.put(VihicalCalculateController());
  RemoveRequest removeRequest = Get.put(RemoveRequest());
  ResendRequestApiController resendRequestApiController =
      Get.put(ResendRequestApiController());

  bool retryLoading = false;

  return Get.bottomSheet(
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    StatefulBuilder(
      builder: (context, setSheetState) {
        return Container(
          width: Get.width,
          decoration: BoxDecoration(
            color: notifier.containercolore,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Non-safe area content
              SafeArea(
                top: false,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Drag handle
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 24),
                          decoration: BoxDecoration(
                            color: notifier.textColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      // Double-circle empty state icon
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFF6C945).withOpacity(0.08),
                            ),
                          ),
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFF6C945).withOpacity(0.13),
                            ),
                          ),
                          const Icon(
                            Icons.search_off_rounded,
                            size: 44,
                            color: Color(0xFFF6C945),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Title
                      Text(
                        "No Rides Available",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: notifier.textColor,
                          letterSpacing: -0.5,
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      // Subtitle
                      Text(
                        "Demand is high right now and all drivers are busy. We recommend waiting a moment.",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: notifier.textColor.withOpacity(0.5),
                          letterSpacing: -0.3,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
              // Buttons with SafeArea bottom
              SafeArea(
                top: false,
                bottom: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Retry button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: retryLoading
                              ? null
                              : () async {
                                  setSheetState(() => retryLoading = true);
                                  try {
                                    // Always fetch the current request state
                                    // from the server first. vihicalCalculateModel
                                    // may have stale/empty driverIds at this point
                                    // which would cause resendrequestApi to fail
                                    // even though the request still exists.
                                    final upcomingCtrl =
                                        Get.find<UpcomingRequestController>();
                                    await upcomingCtrl.upcomingRequestApi(
                                        uid: useridgloable.toString());

                                    final reqList = upcomingCtrl
                                        .allRequestDataModelupcoming
                                        .value
                                        ?.reuqestList;

                                    if (reqList == null || reqList.isEmpty) {
                                      // Truly no request on server
                                      showAppToast(
                                          "No active request found. Please book again.");
                                      Get.offAll(() => BottomNavBarScreen());
                                      return;
                                    }

                                    final req = reqList.first;
                                    final reqId = req.id?.toString() ?? '';
                                    // Use driver list from the live request record.
                                    // Fall back to vihicalCalculateModel only if
                                    // the upcoming record has no driver list.
                                    final List driverIds =
                                        (req.driverIdList != null &&
                                                req.driverIdList!.isNotEmpty)
                                            ? req.driverIdList!
                                            : (vihicalCalculateController
                                                    .vihicalCalculateModel
                                                    ?.driverId ??
                                                []);

                                    if (driverIds.isEmpty) {
                                      // No drivers available to retry with
                                      showAppToast(
                                          "No drivers found nearby. Please try again later.");
                                      setSheetState(() => retryLoading = false);
                                      return;
                                    }

                                    final value =
                                        await resendRequestApiController
                                            .resendrequestApi(
                                      uid: useridgloable.toString(),
                                      driverid: driverIds,
                                      tip: tipPrice.toInt(),
                                    );

                                    if (value == null ||
                                        value["Result"] != true) {
                                      // Server explicitly rejected — request gone
                                      showAppToast(value?["message"]
                                              ?.toString() ??
                                          "Request timed out. Please book a new ride.");
                                      Get.offAll(() => BottomNavBarScreen());
                                      return;
                                    }

                                    // Dispatch to drivers via socket
                                    final activeRequestId = Get.find<
                                                AddVihicalCalculateController>()
                                            .addVihicalCalculateModel
                                            ?.id ??
                                        reqId;
                                    socket.emit('vehiclerequest', {
                                      'requestid': activeRequestId,
                                      'driverid': driverIds,
                                      'c_id': useridgloable,
                                      'tip': tipPrice.toInt(),
                                    });

                                    saveSearchStart(requestId: request_id);
                                    safeBack();
                                    commonbottomsheetrequestsend(
                                      context: Get.context!,
                                      uid: useridgloable.toString(),
                                    );
                                  } catch (e) {
                                    print('[retry] Error: $e');
                                    setSheetState(() => retryLoading = false);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: retryLoading
                                ? const Color(0xFFF6C945).withOpacity(0.5)
                                : const Color(0xFFF6C945),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: retryLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor:
                                        AlwaysStoppedAnimation(Colors.black54),
                                  ),
                                )
                              : Text(
                                  "Retry",
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Change Vehicle button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: retryLoading
                              ? null
                              : () {
                                  clearSearchStart();
                                  removeRequest
                                      .removeApi(uid: useridgloable.toString())
                                      .then((value) {});
                                  // Just close the sheet — the pickup/drop
                                  // vehicle selection screen is already
                                  // in the stack underneath
                                  safeBack();
                                },
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: notifier.isDark
                                ? Colors.white.withOpacity(0.06)
                                : Colors.grey.shade100,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: notifier.isDark
                                    ? Colors.white.withOpacity(0.08)
                                    : Colors.grey.shade200,
                              ),
                            ),
                          ),
                          child: Text(
                            "Change Vehicle",
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: notifier.textColor.withOpacity(0.7),
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 64),
            ],
          ),
        );
      },
    ),
  );
}

/// Universal pickup → drop route card with distance/time chips.
///
/// [pickupTitle] / [pickupSubtitle] — pickup address.
/// [dropTitle] / [dropSubtitle] — drop address.
/// [pickupDistance] / [pickupDuration] — chips shown on the pickup row (e.g. driver-to-customer).
/// [dropDistance] / [dropDuration] — chips shown on the drop row (e.g. ride km/min).
/// Pass `null` or empty string to hide any chip.
class RouteCard extends StatelessWidget {
  final String pickupTitle;
  final String pickupSubtitle;
  final String dropTitle;
  final String dropSubtitle;
  final String? pickupDistance;
  final String? pickupDuration;
  final String? dropDistance;
  final String? dropDuration;
  final bool isDark;

  const RouteCard({
    super.key,
    required this.pickupTitle,
    this.pickupSubtitle = '',
    required this.dropTitle,
    this.dropSubtitle = '',
    this.pickupDistance,
    this.pickupDuration,
    this.dropDistance,
    this.dropDuration,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    const accentYellow = Color(0xFFE7C334);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textSecondary = isDark ? Colors.white60 : Colors.grey.shade500;
    final labelColor = isDark ? Colors.white38 : Colors.grey.shade500;

    return Column(
      children: [
        // ── Pickup row ──

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.green[600],
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Pickup".tr,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: labelColor,
                          fontFamily: AppFonts.fontFamily,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const Spacer(),
                      if (_hasChip(pickupDistance) || _hasChip(pickupDuration))
                        _buildChips(
                          distance: pickupDistance,
                          duration: pickupDuration,
                          accentYellow: accentYellow,
                          textPrimary: textPrimary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    pickupTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                      fontFamily: AppFonts.fontFamily,
                      letterSpacing: -0.2,
                      height: 1.3,
                    ),
                  ),
                  if (pickupSubtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      pickupSubtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: textSecondary,
                        fontFamily: AppFonts.fontFamily,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),

        // ── Connector line ──
        Row(
          children: [
            SizedBox(
              width: 10,
              child: Center(
                child: Container(
                  width: 1.5,
                  height: 20,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: Colors.grey.withOpacity(0.3),
                ),
              ),
            ),
          ],
        ),

        // ── Drop row ──
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                const SizedBox(height: 3),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: accentYellow,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        "Drop-off".tr,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: labelColor,
                          fontFamily: AppFonts.fontFamily,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const Spacer(),
                      if (_hasChip(dropDistance) || _hasChip(dropDuration))
                        _buildChips(
                          distance: dropDistance,
                          duration: dropDuration,
                          accentYellow: accentYellow,
                          textPrimary: textPrimary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (dropTitle.isNotEmpty)
                    Text(
                      dropTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        fontFamily: AppFonts.fontFamily,
                        letterSpacing: -0.2,
                        height: 1.3,
                      ),
                    ),
                  if (dropSubtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      dropSubtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: textSecondary,
                        fontFamily: AppFonts.fontFamily,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  bool _hasChip(String? value) => value != null && value.isNotEmpty;

  Widget _buildChips({
    String? distance,
    String? duration,
    required Color accentYellow,
    required Color textPrimary,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_hasChip(distance))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accentYellow.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.navigation_rounded, size: 12, color: accentYellow),
                const SizedBox(width: 4),
                Text(
                  distance!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    fontFamily: AppFonts.fontFamily,
                  ),
                ),
              ],
            ),
          ),
        if (_hasChip(distance) && _hasChip(duration)) const SizedBox(width: 6),
        if (_hasChip(duration))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accentYellow.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.access_time_rounded, size: 12, color: accentYellow),
                const SizedBox(width: 4),
                Text(
                  duration!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    fontFamily: AppFonts.fontFamily,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
