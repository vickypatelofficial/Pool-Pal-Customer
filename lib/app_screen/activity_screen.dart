import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/app_screen/dosti/dosti_history_screen.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/all_request_data_api_controller.dart';
import 'package:poolpal/api_code/ride_service_controller.dart';
import 'package:poolpal/api_model/all_service_request_model.dart';
import 'package:poolpal/app_screen/driver_detail_screen.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/app_screen/my_ride_detail_screen.dart';
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/app_screen/ride_complete_payment_screen.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/common_code/app_bar_back_button.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/locale_controller.dart';
import 'package:poolpal/common_code/common_flow_screen.dart';
import 'package:poolpal/timer_screen.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:poolpal/utills/app_fonts.dart';

class TripHistoryScreen extends StatefulWidget {
  TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen>
    with TickerProviderStateMixin {
  final RideServiceController rideController = Get.put(RideServiceController());
  final AllRequestDataApiController allRequestDataApiController =
      Get.put(AllRequestDataApiController());

  late final TabController _serviceTab;

  var userid;
  var currencyy;
  bool isLoadingPastBookings = true;
  int _lastNavIndex = -1;

  @override
  void initState() {
    super.initState();
    _serviceTab = TabController(length: 2, vsync: this);
    _serviceTab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _serviceTab.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nav = Provider.of<BottomNavProvider>(context, listen: true);
    if (nav.currentIndex == 1 && _lastNavIndex != 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initializeData();
      });
    }
    _lastNavIndex = nav.currentIndex;
  }

  Future<void> _initializeData() async {
    if (mounted) setState(() => isLoadingPastBookings = true);
    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      var uid = preferences.getString("userLogin");
      var currency = preferences.getString("currenci");

      if (uid != null && uid.isNotEmpty) {
        var decodeUid = jsonDecode(uid);
        userid = decodeUid['id'];
        currencyy = currency != null && currency.isNotEmpty
            ? jsonDecode(currency)
            : "₹";
      }

      if (userid != null) {
        await Future.wait([
          // Paginated past rides (completed + cancelled)
          allRequestDataApiController.fetchPastRides(uid: userid.toString()),
          // Upcoming/ongoing ride card (single call instead of two duplicate calls)
          rideController.fetchAllServiceRequests(
            uid: userid.toString(),
            status: "upcoming",
            bookingType: "taxi",
          ),
        ]);
      }

      if (mounted)
        setState(() {
          isLoadingPastBookings = false;
        });
    } catch (e, stackTrace) {
      print("Error initializing activity data: $e");
      print("Stack trace: $stackTrace");
      if (mounted)
        setState(() {
          isLoadingPastBookings = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorNotifier = Provider.of<ColorNotifier>(context);
    final localeController = Get.find<LocaleController>();
    final isDark = colorNotifier.isDark;
    final bgColor = isDark ? const Color(0xff111827) : const Color(0xffFFFFFF);
    final cardColor = isDark ? const Color(0xff1E2533) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xff111827);
    final textSecondary =
        isDark ? const Color(0xff9CA3AF) : const Color(0xff6B7280);
    final dividerColor =
        isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);

    return Obx(() {
      localeController.locale.value;
      return Scaffold(
        backgroundColor: bgColor,
        appBar: _buildAppBar(isDark, cardColor, textPrimary),
        body: Column(
          children: [
            // ── Service tab switcher ─────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF3A3A3C) : Colors.black.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  children: [
                    _tabBtn(0, 'Taxi', Icons.local_taxi_rounded, isDark),
                    _tabBtn(1, 'Dosti', Icons.people_rounded, isDark),
                  ],
                ),
              ),
            ),
            // ── Tab content ──────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _serviceTab,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  // ── TAB 0: Taxi ──────────────────────────────
                  RefreshIndicator(
                    color: theamcolor,
                    onRefresh: _initializeData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                // ── ONGOING SECTION ─────────────────────────────────────────────
                _sectionLabel("Ongoing".tr, textPrimary),
                const SizedBox(height: 12),

                Obx(() {
                  if (rideController.isLoading.value) {
                    return _ongoingShimmer(isDark, cardColor);
                  }

                  final data = rideController.serviceRequest.value;
                  final list = data?.requestList;

                  if (list == null || list.isEmpty) {
                    return _ongoingEmptyState(
                        cardColor, textPrimary, textSecondary, dividerColor);
                  }

                  final ride = list.first;
                  // Prefer driver_eta_minutes (actual ETA to pickup), fallback to tot_minute
                  final etaMinutes = ride.driverEtaMinutes != null
                      ? ride.driverEtaMinutes!.toInt()
                      : (ride.totMinute?.toInt() ?? 0);
                  return _ongoingCard(
                    ride: ride,
                    eta: etaMinutes,
                    cardColor: cardColor,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    dividerColor: dividerColor,
                  );
                }),

                const SizedBox(height: 28),

                // ── PAST BOOKINGS SECTION ────────────────────────────────────────
                GetBuilder<AllRequestDataApiController>(
                  builder: (controller) {
                    final allPastRides = controller.pastRides;
                    final hasPast = allPastRides.isNotEmpty;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _sectionLabel("Past Bookings".tr, textPrimary),
                            GestureDetector(
                              onTap: hasPast
                                  ? () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const MyRideScreen(),
                                        ),
                                      );
                                    }
                                  : null,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: hasPast
                                      ? theamcolor.withValues(alpha: 0.12)
                                      : dividerColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  "View All".tr,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: hasPast
                                        ? theamcolor
                                        : textSecondary.withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (isLoadingPastBookings && allPastRides.isEmpty)
                          Column(
                            children: [
                              _pastBookingCardShimmer(isDark, cardColor),
                              const SizedBox(height: 12),
                              _pastBookingCardShimmer(isDark, cardColor),
                            ],
                          )
                        else if (!hasPast)
                          _pastEmptyState(cardColor, textPrimary, textSecondary)
                        else
                          Column(
                            children: [
                              ...allPastRides.map((ride) {
                                final isCancelled =
                                    ride.status?.toString() == '4';
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _pastBookingCard(
                                    ride: ride,
                                    isCancelled: isCancelled,
                                    cardColor: cardColor,
                                    textPrimary: textPrimary,
                                    textSecondary: textSecondary,
                                    dividerColor: dividerColor,
                                  ),
                                );
                              }),
                              // Load more / loading indicator
                              if (controller.hasMore)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: controller.isLoading
                                      ? Center(
                                          child: SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: theamcolor,
                                            ),
                                          ),
                                        )
                                      : GestureDetector(
                                          onTap: () =>
                                              allRequestDataApiController
                                                  .fetchMorePastRides(
                                                      uid: userid.toString()),
                                          child: Center(
                                            child: Text(
                                              "Load more".tr,
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: theamcolor,
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                            ],
                          ),
                      ],
                    );
                  },
                ),
                        ],
                      ),
                    ),
                  ),
                  // ── TAB 1: Dosti ─────────────────────────────
                  DostiHistoryScreen(isDark: isDark),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _tabBtn(int index, String label, IconData icon, bool isDark) {
    final selected = _serviceTab.index == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          _serviceTab.animateTo(index);
          setState(() {});
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: selected ? theamcolor : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14,
                  color: selected ? Colors.white : (isDark ? Colors.white54 : Colors.grey.shade500)),
              const SizedBox(width: 5),
              Text(label,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : (isDark ? Colors.white54 : Colors.grey.shade500),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  // ─── AppBar ────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(
      bool isDark, Color cardColor, Color textPrimary) {
    return AppBar(
      elevation: 0,
      automaticallyImplyLeading: false,
      leading: buildAppBarBackButton(context: context),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      title: Text(
        "Activity".tr,
        style: const TextStyle(
          fontFamily: AppFonts.fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1A1A1A),
          letterSpacing: -0.3,
        ),
      ),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: Colors.grey.shade200,
          height: 1,
        ),
      ),
    );
  }

  // ─── Section label with yellow accent bar ─────────────────────────────────
  Widget _sectionLabel(String text, Color textPrimary) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppFonts.fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Color(0xFF1A1A1A),
        letterSpacing: -0.2,
      ),
    );
  }

  // ─── Ongoing empty state ──────────────────────────────────────────────────
  Widget _ongoingEmptyState(Color cardColor, Color textPrimary,
      Color textSecondary, Color dividerColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Icon(
              Icons.directions_car_outlined,
              size: 26,
              color: theamcolor,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "No active ride".tr,
            style: const TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Your ongoing trips will appear here".tr,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 13,
              color: Colors.grey.shade500,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ─── Past bookings empty state ────────────────────────────────────────────
  Widget _pastEmptyState(
      Color cardColor, Color textPrimary, Color textSecondary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 28,
              color: theamcolor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "No trips yet".tr,
            style: const TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Once you complete or cancel a ride,\nit will show up here.".tr,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 13,
              color: Colors.grey.shade500,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ─── Ongoing card ─────────────────────────────────────────────────────────
  Widget _ongoingCard({
    required RequestList ride,
    required int eta,
    required Color cardColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color dividerColor,
  }) {
    final vehicleName = ride.vehicleName ?? "Vehicle";
    final vehicleImage = ride.vehicleImage;
    final status = ride.status?.toString() ?? '';

    // Status label based on ride status
    final String statusLabel;
    switch (status) {
      case "1":
        statusLabel = "Driver on the way".tr;
        break;
      case "2":
      case "4":
        statusLabel = "Driver arrived".tr;
        break;
      case "3":
      case "5":
        statusLabel = "Ride started".tr;
        break;
      case "6":
        statusLabel = "Heading to drop".tr;
        break;
      case "7":
        statusLabel = "Payment pending".tr;
        break;
      default:
        statusLabel = "Ride in progress".tr;
    }

    final bool showEta = status == "1" && eta > 0;

    return GestureDetector(
      onTap: () => _handleOngoingRideTap(ride),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            // ── Top: Status header ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: theamcolor.withValues(alpha: 0.08),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(13)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: theamcolor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theamcolor,
                    ),
                  ),
                  const Spacer(),
                  if (showEta)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: theamcolor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.access_time_rounded,
                              size: 12, color: Colors.black),
                          const SizedBox(width: 4),
                          Text(
                            "$eta min away",
                            style: const TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // ── Body: Vehicle + Route card ──
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  // Vehicle row
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: vehicleImage != null &&
                                  vehicleImage.toString().isNotEmpty
                              ? Image.network(
                                  vehicleImage.toString(),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.directions_car_rounded,
                                    size: 26,
                                    color: theamcolor,
                                  ),
                                )
                              : Icon(
                                  Icons.directions_car_rounded,
                                  size: 26,
                                  color: theamcolor,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vehicleName,
                              style: const TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Route card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Column(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: theamcolor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Container(
                                width: 1.5,
                                height: 30,
                                margin: const EdgeInsets.symmetric(vertical: 3),
                                color: Colors.grey.shade300,
                              ),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ride.pickup?.title ?? "Pickup",
                                style: const TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                              if ((ride.pickup?.subtitle ?? "").isNotEmpty)
                                Text(
                                  ride.pickup!.subtitle!,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              const SizedBox(height: 14),
                              Text(
                                ride.drop?.title ?? "Drop",
                                style: const TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                              if ((ride.drop?.subtitle ?? "").isNotEmpty)
                                Text(
                                  ride.drop!.subtitle!,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Progress indicator
                  // ClipRRect(
                  //   borderRadius: BorderRadius.circular(6),
                  //   child: LinearProgressIndicator(
                  //     value: 0.45,
                  //     minHeight: 5,
                  //     backgroundColor: theamcolor.withValues(alpha: 0.12),
                  //     valueColor: AlwaysStoppedAnimation<Color>(theamcolor),
                  //   ),
                  // ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleOngoingRideTap(RequestList ride) {
    final status = ride.status?.toString() ?? '';
    final bookingType =
        rideController.serviceRequest.value?.bookingType ?? 'taxi';

    // Fill common global variables used by destination screens
    driver_id = ride.dId.toString();
    vihicalname = ride.vehicleName ?? "";
    vihicalimage = ride.vehicleImage ?? "";
    picktitle = ride.pickup?.title ?? "";
    picksubtitle = ride.pickup?.subtitle ?? "";
    droptitle = ride.drop?.title ?? "";
    dropsubtitle = ride.drop?.subtitle ?? "";
    vihicalrice = double.tryParse(ride.price.toString()) ?? 0;
    tot_hour = ride.runTime?.hour.toString() ?? "0";
    tot_time = ride.runTime?.minute.toString() ?? "0";
    tot_secound = ride.runTime?.second.toString() ?? "0";
    request_id = ride.id.toString();
    droptitlelist
      ..clear()
      ..addAll(
        (ride.dropList ?? []).map(
          (e) => {"title": e["title"], "subt": e["subtitle"]},
        ),
      );

    switch (status) {
      case "1":
      case "2":
        extratime = (rideController.serviceRequest.value?.driverWaitTime ?? 0)
            .toString();
        Get.find<GlobalDriverAcceptClass>().driverdetailfunction(
          lat: double.tryParse(ride.pickup?.latitude ?? '') ?? 0,
          long: double.tryParse(ride.pickup?.longitude ?? '') ?? 0,
          d_id: ride.dId.toString(),
          request_id: ride.id.toString(),
          context: context,
          skipGetBack: true,
          uid: userid?.toString(),
        );
        break;

      case "3":
      case "4":
        otpstatus = true;
        extratime = (rideController.serviceRequest.value?.driverWaitTime ?? 0)
            .toString();
        Get.find<GlobalDriverAcceptClass>().driverdetailfunction(
          lat: double.tryParse(ride.pickup?.latitude ?? '') ?? 0,
          long: double.tryParse(ride.pickup?.longitude ?? '') ?? 0,
          d_id: ride.dId.toString(),
          request_id: ride.id.toString(),
          context: context,
          skipGetBack: true,
          uid: userid?.toString(),
        );
        break;

      case "5":
      case "6":
        _openStartRide(ride);
        break;

      case "7":
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (_) => RideCompletePaymentScreen(
              requestId: ride.id.toString(),
              bookingType: bookingType,
            ),
          ),
        );
        break;
    }
  }

  Future<void> _openStartRide(RequestList ride) async {
    timervarable = (ride.status.toString() == "5");
    livelat = double.tryParse(ride.latitude?.toString() ?? '') ?? 0;
    livelong = double.tryParse(ride.longitude?.toString() ?? '') ?? 0;
    imagenetwork = "${ride.mapImg}";

    droppointstartscreen.clear();
    final dropLat = double.tryParse(ride.drop?.latitude ?? '');
    final dropLng = double.tryParse(ride.drop?.longitude ?? '');
    if (dropLat != null && dropLng != null) {
      droppointstartscreen.add(PointLatLng(dropLat, dropLng));
    }

    drivername = "${ride.firstName} ${ride.lastName}";
    drivervihicalnumber = ride.vehicleNumber ?? "";
    driverimage = "${ride.profileImage}";
    driverrating = ride.avgStar.toString();
    driverlanguage = ride.language.toString();

    final driverDetailController = Get.put(VihicalDriverDetailApiController());
    await driverDetailController.vihicaldriverdetailapi(
      uid: userid?.toString() ?? useridgloable?.toString() ?? '',
      d_id: driver_id,
      request_id: request_id,
    );
    drivercountrycode = driverDetailController
            .vihicalDriverDetailModel?.acceptedDDetail?.primaryCcode ??
        "";

    if (!context.mounted) return;
    final pickLat = double.tryParse(ride.pickup?.latitude ?? '') ?? 0;
    final pickLng = double.tryParse(ride.pickup?.longitude ?? '') ?? 0;
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => DriverDetailScreen(lat: pickLat, long: pickLng),
      ),
    );
  }

  // ─── Past booking card ────────────────────────────────────────────────────
  Widget _pastBookingCard({
    required dynamic ride,
    required bool isCancelled,
    required Color cardColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color dividerColor,
  }) {
    // Parse date/time — API returns "03/07/2026,  09:46 AM" for completed,
    // and "Invalid Date" (literally) for cancelled rides
    String formattedDate = "";
    String formattedTime = "";
    final rawTime = ride.startTime?.toString() ?? "";
    if (rawTime.isNotEmpty && rawTime.toLowerCase() != "invalid date") {
      if (rawTime.contains(",")) {
        final parts = rawTime.split(",");
        formattedDate = parts[0].trim();
        if (parts.length >= 2) formattedTime = parts[1].trim();
      } else {
        formattedDate = rawTime;
      }
    }

    // Status
    final String statusText = isCancelled ? "Cancelled" : "Completed";
    final Color statusBg =
        isCancelled ? const Color(0xffFEF2F2) : const Color(0xffECFDF5);
    final Color statusFg =
        isCancelled ? const Color(0xffDC2626) : const Color(0xff059669);
    final IconData statusIcon = isCancelled
        ? Icons.cancel_outlined
        : Icons.check_circle_outline_rounded;

    final pickupTitle = ride.pickup?.title ?? "Pickup Location";
    final pickupSubtitle = ride.pickup?.subtitle ?? "";
    final dropTitle = ride.drop?.title ?? "Drop Location";
    final dropSubtitle = ride.drop?.subtitle ?? "";
    final vehicleName = ride.vehicleName ?? "Vehicle";
    final vehicleImage = ride.vehicleImage;
    final num priceVal = (ride.finalPrice != null && (ride.finalPrice ?? 0) > 0)
        ? ride.finalPrice!
        : ride.price ?? 0;
    final String pName = ride.pName ?? '';
    final String priceLabel = priceVal > 0
        ? "${pName.isNotEmpty ? '$pName ' : ''}${currencyy ?? '₹'}${priceVal.toStringAsFixed(0)}"
        : isCancelled
            ? "--"
            : "${currencyy ?? '₹'}0";

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // ── Header: Vehicle + Status + Price ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Row(
              children: [
                // Vehicle image
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: vehicleImage != null &&
                            vehicleImage.toString().isNotEmpty
                        ? Image.network(
                            vehicleImage.toString(),
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Image.asset(
                              "assets/images/scooty.png",
                              fit: BoxFit.contain,
                            ),
                          )
                        : Image.asset(
                            "assets/images/scooty.png",
                            fit: BoxFit.contain,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                // Vehicle name + date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicleName,
                        style: const TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      if (formattedDate.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          formattedTime.isNotEmpty
                              ? "$formattedDate · $formattedTime"
                              : formattedDate,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Price
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      priceLabel,
                      style: const TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 11, color: statusFg),
                          const SizedBox(width: 3),
                          Text(
                            statusText,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Route card ──
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Route dots + line
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: theamcolor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Container(
                        width: 1.5,
                        height: 30,
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        color: Colors.grey.shade300,
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Pickup + Drop text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pickupTitle,
                        style: const TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      if (pickupSubtitle.isNotEmpty)
                        Text(
                          pickupSubtitle,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      const SizedBox(height: 14),
                      Text(
                        dropTitle,
                        style: const TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      if (dropSubtitle.isNotEmpty)
                        Text(
                          dropSubtitle,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Action buttons ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: _actionButton(
                    label: "Details".tr,
                    filled: false,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MyRideDetailScreen(
                            request_id: ride.id?.toString() ?? "",
                            status: statusText.toLowerCase(),
                            invoiceUrl: ride.invoiceUrl,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _actionButton(
                    label: "Book Again".tr,
                    filled: true,
                    onTap: () {
                      picktitle = ride.pickup?.title ?? "";
                      picksubtitle = ride.pickup?.subtitle ?? "";
                      droptitle = ride.drop?.title ?? "";
                      dropsubtitle = ride.drop?.subtitle ?? "";

                      latitudepick = double.tryParse(
                              ride.pickup?.latitude?.toString() ?? '0') ??
                          0.0;
                      longitudepick = double.tryParse(
                              ride.pickup?.longitude?.toString() ?? '0') ??
                          0.0;
                      latitudedrop = double.tryParse(
                              ride.drop?.latitude?.toString() ?? '0') ??
                          0.0;
                      longitudedrop = double.tryParse(
                              ride.drop?.longitude?.toString() ?? '0') ??
                          0.0;

                      pickupcontroller.text = picktitle;
                      dropcontroller.text = droptitle;

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PickupDropPoint(
                            pagestate: false,
                            bidding: "0",
                            bookAgain: true,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 40,
      child: filled
          ? ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: theamcolor,
                foregroundColor: Colors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: theamcolor,
                side: BorderSide(color: Colors.grey.shade300),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
    );
  }

  // ─── Ongoing shimmer ───────────────────────────────────────────────────────
  Widget _ongoingShimmer(bool isDark, Color cardColor) {
    final shimmerBase =
        isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);
    final shimmerHighlight =
        isDark ? const Color(0xff374151) : const Color(0xffFAFAFA);

    return Shimmer.fromColors(
      baseColor: shimmerBase,
      highlightColor: shimmerHighlight,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            // Header
            Container(
              height: 46,
              decoration: BoxDecoration(
                color: shimmerBase,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _shimmerBox(12, double.infinity, shimmerBase),
                        const SizedBox(height: 10),
                        _shimmerBox(12, 180, shimmerBase),
                        const SizedBox(height: 16),
                        _shimmerBox(5, double.infinity, shimmerBase),
                        const SizedBox(height: 6),
                        _shimmerBox(10, 100, shimmerBase),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  _shimmerCircle(64, shimmerBase),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Past booking card shimmer ────────────────────────────────────────────
  Widget _pastBookingCardShimmer(bool isDark, Color cardColor) {
    final shimmerBase =
        isDark ? const Color(0xff2D3748) : const Color(0xffF3F4F6);
    final shimmerHighlight =
        isDark ? const Color(0xff374151) : const Color(0xffFAFAFA);

    return Shimmer.fromColors(
      baseColor: shimmerBase,
      highlightColor: shimmerHighlight,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _shimmerBox(60, 60, shimmerBase, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _shimmerBox(15, 100, shimmerBase),
                            const Spacer(),
                            _shimmerBox(22, 72, shimmerBase, radius: 20),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _shimmerBox(11, double.infinity, shimmerBase),
                        const SizedBox(height: 6),
                        _shimmerBox(11, 150, shimmerBase),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _shimmerBox(11, 80, shimmerBase),
                            const Spacer(),
                            _shimmerBox(15, 50, shimmerBase),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: shimmerBase),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Row(
                children: [
                  Expanded(
                      child: _shimmerBox(40, double.infinity, shimmerBase,
                          radius: 12)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _shimmerBox(40, double.infinity, shimmerBase,
                          radius: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerBox(double height, double width, Color color,
      {double radius = 6}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _shimmerCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ─── Ongoing card shimmer (standalone widget) ──────────────────────────────
class OngoingCardShimmer extends StatelessWidget {
  const OngoingCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xffF3F4F6),
      highlightColor: const Color(0xffFAFAFA),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Container(
              height: 46,
              decoration: const BoxDecoration(
                color: Color(0xffF3F4F6),
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sBox(12, double.infinity),
                        const SizedBox(height: 10),
                        _sBox(12, 180),
                        const SizedBox(height: 16),
                        _sBox(5, double.infinity),
                        const SizedBox(height: 6),
                        _sBox(10, 120),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: Color(0xffF3F4F6),
                      shape: BoxShape.circle,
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

  Widget _sBox(double h, double w) => Container(
        height: h,
        width: w,
        decoration: BoxDecoration(
          color: const Color(0xffF3F4F6),
          borderRadius: BorderRadius.circular(6),
        ),
      );
}
