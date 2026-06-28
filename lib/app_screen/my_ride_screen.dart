// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:poolpal/app_screen/my_ride_detail_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/parcel_screens/parcel_ride_complete_screen.dart';
import '../api_code/all_request_data_api_controller.dart';
import '../api_code/vihical_ride_complete_order_api_controller.dart';
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import '../timer_screen.dart';
import 'driver_startride_screen.dart';
import 'home_screen.dart';
import 'ride_complete_payment_screen.dart';

// ── Brand constants ───────────────────────────────────────────────────────────
const Color _kPrimary = Color(0xFFE7C334);
const Color _kGreen = Color(0xFF16A34A);
const Color _kBlue = Color(0xFF2563EB);
const Color _kRed = Color(0xFFDC2626);
const Color _kAmber = Color(0xFFF59E0B);
const Color _kDarkSurface = Color(0xFF252527);
const Color _kDarkBg = Color(0xFF1A1A1C);

String appstatus = "";
String appstatusid = "";
String runtimestatusid = "";
bool driveridloader = false;
String plusetimer = "";

class MyRideScreen extends StatefulWidget {
  const MyRideScreen({super.key});

  @override
  State<MyRideScreen> createState() => _MyRideScreenState();
}

class _MyRideScreenState extends State<MyRideScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() => setState(() {}));
    datagetfunction();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  var decodeUid;
  var userid;
  var currencyy;

  AllRequestDataApiController allRequestDataApiController =
      Get.put(AllRequestDataApiController());
  GlobalDriverAcceptClass globalDriverAcceptClass =
      Get.put(GlobalDriverAcceptClass());

  bool loader = true;

  datagetfunction() async {
    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      var uid = preferences.getString("userLogin");
      var currency = preferences.getString("currenci");
      if (uid == null) return;
      decodeUid = jsonDecode(uid);
      currencyy = currency != null ? jsonDecode(currency) : "₹";
      userid = decodeUid['id'];
      print("++++:---  $userid");
      print("++ currencyy ++:---  $currencyy");
      await Future.wait([
        allRequestDataApiController.allrequestApi(
            uid: userid.toString(), status: "upcoming"),
        allRequestDataApiController.allrequestApi(
            uid: userid.toString(), status: "completed"),
        allRequestDataApiController.allrequestApi(
            uid: userid.toString(), status: "cancelled"),
      ]);
      setState(() {
        loader = false;
      });
    } catch (e) {
      print("Error loading rides: $e");
      setState(() {
        loader = false;
      });
    }
  }

  ColorNotifier notifier = ColorNotifier();

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Color _statusColor(String? s) {
    final n = int.tryParse(s ?? '') ?? 0;
    if (n == 7) return _kAmber;
    if (n >= 5) return _kBlue;
    return _kAmber;
  }

  String _statusLabel(String? s) {
    final n = int.tryParse(s ?? '') ?? 0;
    if (n == 1) return 'Searching';
    if (n == 2) return 'Driver Arriving';
    if (n == 3) return 'OTP';
    if (n == 5 || n == 6) return 'On Ride';
    if (n == 7) return 'Payment Pending';
    return 'In Progress';
  }

  TextStyle _ts(double size, FontWeight weight, Color color,
          {double spacing = -0.2, double height = 1.3}) =>
      GoogleFonts.roboto(
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: spacing,
          height: height);

  // ── Route indicator column ───────────────────────────────────────────────────
  Widget _routeIndicator() {
    return Column(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration:
              const BoxDecoration(color: _kGreen, shape: BoxShape.circle),
        ),
        Container(width: 1.5, height: 30, color: Color(0xFFD1D5DB)),
        Container(
          width: 9,
          height: 9,
          decoration: const BoxDecoration(color: _kRed, shape: BoxShape.circle),
        ),
      ],
    );
  }

  // ── Status badge ──────────────────────────────────────────────────────────────
  Widget _badge({required Color color, required String label, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.30), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 12),
            const SizedBox(width: 3),
          ],
          Text(label, style: _ts(11, FontWeight.w600, color, spacing: -0.1)),
        ],
      ),
    );
  }

  // ── Payment waiting badge (animated) ─────────────────────────────────────────
  Widget _paymentWaitingBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _kAmber.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kAmber.withValues(alpha: 0.30), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: _kAmber,
            ),
          ),
          const SizedBox(width: 5),
          Text('Pay Online',
              style: _ts(11, FontWeight.w600, _kAmber, spacing: -0.1)),
        ],
      ),
    );
  }

  // ── "View Details" link ───────────────────────────────────────────────────────
  Widget _viewDetails() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('View Details'.tr,
              style: _ts(13, FontWeight.w600, _kPrimary, spacing: -0.2)),
          const SizedBox(width: 3),
          const Icon(Icons.arrow_forward_ios_rounded,
              color: _kPrimary, size: 11),
        ],
      );

  // ── Ride card ─────────────────────────────────────────────────────────────────
  Widget _rideCard({
    required String? vehicleImage,
    required String? vehicleName,
    required String? startTime,
    required String? pickupTitle,
    required String? dropTitle,
    required String? totalPrice,
    required String? paymentName,
    required Widget statusBadge,
    required Widget? actionRow,
    required VoidCallback onTap,
    String? pickupSubtitle,
    String? dropSubtitle,
  }) {
    final isDark = notifier.isDark;
    final cardBg = isDark ? _kDarkSurface : Colors.white;
    final borderColor = isDark ? const Color(0xFF3A3A3C) : Colors.grey.shade200;
    final dividerCol = isDark ? const Color(0xFF3A3A3C) : Colors.grey.shade200;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.grey.shade400 : const Color(0xFF757575);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 3))
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Vehicle image — yellow-tinted tile like reference
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _kPrimary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Image.network(
                      "${vehicleImage ?? ''}",
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Image.asset(
                        'assets/images/Motorcycle.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vehicleName ?? '',
                          style: _ts(16, FontWeight.w700, textPrimary,
                              spacing: -0.5),
                        ),
                        if ((startTime ?? '').isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded,
                                  size: 13, color: textMuted),
                              const SizedBox(width: 4),
                              Text(
                                "${startTime!.split(",").first}, ${startTime.split(",").last}",
                                style: _ts(12, FontWeight.w600, textMuted),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  statusBadge,
                ],
              ),
            ),

            // ── Route ───────────────────────────────────────────────────────
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: RouteCard(
                pickupTitle: pickupTitle ?? '',
                dropTitle: dropTitle ?? '',
                pickupSubtitle: pickupSubtitle ?? '',
                dropSubtitle: dropSubtitle ?? '',
                isDark: isDark,
              ),
            ),

            const SizedBox(height: 14),

            // ── Footer ──────────────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: dividerCol, width: 1)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if ((totalPrice ?? '').isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total',
                            style: _ts(11, FontWeight.w600, textMuted)),
                        const SizedBox(height: 2),
                        Text(
                          "${paymentName ?? ''} ${currencyy ?? ''}${totalPrice ?? ''}",
                          style: _ts(17, FontWeight.w700, textPrimary,
                              spacing: -0.5),
                        ),
                      ],
                    )
                  else
                    const SizedBox(),
                  if (actionRow != null) actionRow,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────────
  Widget _emptyState(
      {required String title,
      required String subtitle,
      required IconData icon,
      required Color color}) {
    final textPrimary =
        notifier.isDark ? Colors.white : const Color(0xFF111827);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: color.withValues(alpha: 0.75)),
            ),
            const SizedBox(height: 20),
            Text(title,
                style: _ts(17, FontWeight.w700, textPrimary, spacing: -0.4),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(subtitle,
                style:
                    _ts(13, FontWeight.w400, Colors.grey.shade500, height: 1.5),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);

    final bg = notifier.isDark ? _kDarkBg : Colors.white;
    final textPrimary =
        notifier.isDark ? Colors.white : const Color(0xFF111827);

    // Per-tab accent colors
    const tabColors = [_kBlue, _kGreen, _kRed];
    final tabLabels = ['InProgress'.tr, 'Completed'.tr, 'Cancelled'.tr];
    final idx = _tabController.index;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: notifier.isDark
                    ? const Color(0xFF2C2C2E)
                    : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_back_ios_rounded,
                  size: 18, color: textPrimary),
            ),
          ),
        ),
        centerTitle: true,
        title: Text(
          'My Rides'.tr,
          style: _ts(18, FontWeight.w700, textPrimary, spacing: -0.5),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(
            height: 0.5,
            color: notifier.isDark
                ? const Color(0xFF3A3A3C)
                : Colors.black.withValues(alpha: 0.06),
          ),
        ),
      ),
      body: GetBuilder<AllRequestDataApiController>(
        builder: (ctrl) {
          if (loader) return _buildShimmerLoading();

          return Column(
            children: [
              const SizedBox(height: 20),

              // ── Tab selector ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: notifier.isDark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: notifier.isDark
                          ? const Color(0xFF3A3A3C)
                          : Colors.black.withValues(alpha: 0.06),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: List.generate(3, (i) {
                      final selected = idx == i;
                      final color = tabColors[i];
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => _tabController.animateTo(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeInOut,
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: selected
                                  ? color
                                  : color.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              tabLabels[i],
                              style: _ts(
                                13,
                                selected ? FontWeight.w700 : FontWeight.w500,
                                selected ? Colors.white : color,
                                spacing: -0.2,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Tab content ─────────────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildInProgressTab(ctrl),
                    _buildCompletedTab(ctrl),
                    _buildCancelledTab(ctrl),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  IN-PROGRESS TAB
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildInProgressTab(AllRequestDataApiController ctrl) {
    final list = ctrl.allRequestDataModelupcoming?.reuqestList ?? [];

    if (list.isEmpty) {
      return _emptyState(
        title: 'No Active Rides',
        subtitle:
            'You have no rides in progress right now.\nBook a ride to get started!',
        icon: Icons.directions_car_outlined,
        color: _kBlue,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        final statusStr = item.status?.toString() ?? '';

        final isStatus7 = statusStr == '7';
        final isOnlinePayment =
            (item.pName ?? '').toLowerCase().contains('online');
        final showPaymentWaiting = isStatus7 && isOnlinePayment;

        return _rideCard(
          vehicleImage: item.vehicleImage,
          vehicleName: item.vehicleName,
          startTime: item.startTime,
          pickupTitle: item.pickup?.title,
          dropTitle: item.drop?.title,
          pickupSubtitle: item.pickup?.subtitle,
          dropSubtitle: item.drop?.subtitle,
          totalPrice: item.finalPrice?.toString(),
          paymentName: item.pName,
          statusBadge: showPaymentWaiting
              ? _paymentWaitingBadge()
              : _badge(
                  color: _statusColor(statusStr),
                  label: _statusLabel(statusStr),
                  icon: Icons.radio_button_checked_rounded),
          actionRow: showPaymentWaiting
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Pay Now'.tr,
                        style:
                            _ts(13, FontWeight.w600, _kAmber, spacing: -0.2)),
                    const SizedBox(width: 3),
                    const Icon(Icons.arrow_forward_ios_rounded,
                        color: _kAmber, size: 11),
                  ],
                )
              : isStatus7
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Pay Cash'.tr,
                            style: _ts(13, FontWeight.w600, _kGreen,
                                spacing: -0.2)),
                        const SizedBox(width: 3),
                        const Icon(Icons.arrow_forward_ios_rounded,
                            color: _kGreen, size: 11),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Open'.tr,
                            style: _ts(13, FontWeight.w600, _kPrimary,
                                spacing: -0.2)),
                        const SizedBox(width: 3),
                        const Icon(Icons.arrow_forward_ios_rounded,
                            color: _kPrimary, size: 11),
                      ],
                    ),
          onTap: () {
            setState(() {
              appstatus = item.status.toString();
              runtimestatusid = item.runTime?.status.toString() ?? '';
              appstatusid = item.id.toString();

              if (appstatus == "1") {
                print("IF CONDITION");
                driveridloader = true;
                loadertimer = true;
                driver_id = item.dId.toString();
                tot_hour = item.runTime?.hour.toString() ?? '';
                tot_time = item.runTime?.minute.toString() ?? '';
                tot_secound = item.runTime?.second.toString() ?? '';
                vihicalname = item.vehicleName.toString();
                vihicalimage = item.vehicleImage.toString();
                picktitle = item.pickup?.title.toString() ?? '';
                picksubtitle = item.pickup?.subtitle.toString() ?? '';
                droptitle = item.drop?.title.toString() ?? '';
                dropsubtitle = item.drop?.subtitle.toString() ?? '';
                request_id = item.id.toString();
                vihicalrice = double.parse(item.price.toString());
                for (int i = 0; i < (item.dropList?.length ?? 0); i++) {
                  var d = item.dropList![i];
                  droptitlelist
                      .add({"title": d['title'], "subt": d['subtitle']});
                }
                globalDriverAcceptClass.driverdetailfunction(
                    lat: double.parse(item.pickup?.latitude.toString() ?? '0'),
                    long:
                        double.parse(item.pickup?.longitude.toString() ?? '0'),
                    d_id: "${item.dId}",
                    request_id: "${item.reqId}",
                    context: context);
              } else if (appstatus == "2") {
                driveridloader = true;
                loadertimer = true;
                plusetimer = item.runTime?.status.toString() ?? '';
                extratime = ctrl.allRequestDataModelupcoming?.driverWaitTime
                        .toString() ??
                    '';
                driver_id = item.dId.toString();
                tot_hour = item.runTime?.hour.toString() ?? '';
                tot_time = item.runTime?.minute.toString() ?? '';
                tot_secound = item.runTime?.second.toString() ?? '';
                vihicalname = item.vehicleName.toString();
                vihicalimage = item.vehicleImage.toString();
                picktitle = item.pickup?.title.toString() ?? '';
                picksubtitle = item.pickup?.subtitle.toString() ?? '';
                droptitle = item.drop?.title.toString() ?? '';
                dropsubtitle = item.drop?.subtitle.toString() ?? '';
                vihicalrice = double.parse(item.price.toString());
                request_id = item.id.toString();
                for (int i = 0; i < (item.dropList?.length ?? 0); i++) {
                  var d = item.dropList![i];
                  droptitlelist
                      .add({"title": d['title'], "subt": d['subtitle']});
                }
                globalDriverAcceptClass.driverdetailfunction(
                    lat: double.parse(item.pickup?.latitude.toString() ?? '0'),
                    long:
                        double.parse(item.pickup?.longitude.toString() ?? '0'),
                    d_id: "${item.dId}",
                    request_id: "${item.reqId}",
                    context: context);
              } else if (appstatus == "3") {
                print("Status 3 Status:--");
                driveridloader = true;
                loadertimer = true;
                otpstatus = true;
                driver_id = item.dId.toString();
                vihicalname = item.vehicleName.toString();
                vihicalimage = item.vehicleImage.toString();
                tot_hour = item.runTime?.hour.toString() ?? '';
                tot_time = item.runTime?.minute.toString() ?? '';
                tot_secound = item.runTime?.second.toString() ?? '';
                picktitle = item.pickup?.title.toString() ?? '';
                picksubtitle = item.pickup?.subtitle.toString() ?? '';
                droptitle = item.drop?.title.toString() ?? '';
                dropsubtitle = item.drop?.subtitle.toString() ?? '';
                vihicalrice = double.parse(item.price.toString());
                request_id = item.id.toString();
                for (int i = 0; i < (item.dropList?.length ?? 0); i++) {
                  var d = item.dropList![i];
                  droptitlelist
                      .add({"title": d['title'], "subt": d['subtitle']});
                }
                globalDriverAcceptClass.driverdetailfunction(
                    lat: double.parse(item.pickup?.latitude.toString() ?? '0'),
                    long:
                        double.parse(item.pickup?.longitude.toString() ?? '0'),
                    d_id: "${item.dId}",
                    request_id: "${item.id}",
                    context: context);
              } else if (appstatus == "5") {
                print("Status 5 Status:--");
                loadertimer = true;
                timervarable = true;
                vihicalname = item.vehicleName.toString();
                vihicalimage = item.vehicleImage.toString();
                picktitle = item.pickup?.title.toString() ?? '';
                picksubtitle = item.pickup?.subtitle.toString() ?? '';
                droptitle = item.drop?.title.toString() ?? '';
                dropsubtitle = item.drop?.subtitle.toString() ?? '';
                vihicalrice = double.parse(item.price.toString());
                statusridestart = item.status.toString();
                totaldrophour = item.runTime?.hour.toString() ?? '';
                totaldropmint = item.runTime?.minute.toString() ?? '';
                totaldropsecound = item.runTime?.second.toString() ?? '';
                livelat = double.parse(item.latitude.toString());
                livelong = double.parse(item.longitude.toString());
                imagenetwork = "${item.mapImg}";
                droppointstartscreen.add(PointLatLng(
                    double.parse(item.drop?.latitude.toString() ?? '0'),
                    double.parse(item.drop?.longitude.toString() ?? '0')));
                driver_id = item.dId.toString();
                drivername = "${item.firstName} ${item.lastName}";
                drivervihicalnumber = item.vehicleNumber.toString();
                driverimage = "${item.profileImage.toString()}";
                driverrating = item.avgStar.toString();
                driverlanguage = item.language.toString();
                request_id = item.id.toString();
                for (int i = 0; i < (item.dropList?.length ?? 0); i++) {
                  var d = item.dropList![i];
                  droptitlelist
                      .add({"title": d['title'], "subt": d['subtitle']});
                }
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => DriverStartrideScreen(
                            lat: livelat,
                            long: livelong,
                            image: imagenetwork,
                            droppointstartscreen: droppointstartscreen,
                            timervarable: timervarable,
                            totaldrophour: '',
                            totaldropmint: '',
                            totaldropsecound: '',
                            driver_id: driver_id,
                            request_id: request_id,
                            drivercountrycode: drivercountrycode,
                            drivername: drivername,
                            driverphonenumber: driverphonenumber)));
              } else if (appstatus == "6") {
                print("Status 6 Status:--");
                loadertimer = true;
                timervarable = false;
                vihicalname = item.vehicleName.toString();
                vihicalimage = item.vehicleImage.toString();
                driver_id = item.dId.toString();
                picktitle = item.pickup?.title.toString() ?? '';
                picksubtitle = item.pickup?.subtitle.toString() ?? '';
                droptitle = item.drop?.title.toString() ?? '';
                dropsubtitle = item.drop?.subtitle.toString() ?? '';
                vihicalrice = double.parse(item.price.toString());
                statusridestart = item.status.toString();
                drivername = "${item.firstName} ${item.lastName}";
                drivervihicalnumber = item.vehicleNumber.toString();
                driverimage = "${item.profileImage.toString()}";
                driverrating = item.avgStar.toString();
                driverlanguage = item.language.toString();
                request_id = item.id.toString();
                livelat = double.parse(item.latitude.toString());
                livelong = double.parse(item.longitude.toString());
                imagenetwork = "${item.mapImg}";
                droppointstartscreen.add(PointLatLng(
                    double.parse(item.drop?.latitude.toString() ?? '0'),
                    double.parse(item.drop?.longitude.toString() ?? '0')));
                for (int i = 0; i < (item.dropList?.length ?? 0); i++) {
                  var d = item.dropList![i];
                  droptitlelist
                      .add({"title": d['title'], "subt": d['subtitle']});
                }
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => DriverStartrideScreen(
                            lat: livelat,
                            long: livelong,
                            image: imagenetwork,
                            droppointstartscreen: droppointstartscreen,
                            timervarable: timervarable,
                            totaldrophour: '',
                            totaldropmint: '',
                            totaldropsecound: '',
                            driver_id: driver_id,
                            request_id: request_id,
                            drivercountrycode: drivercountrycode,
                            drivername: drivername,
                            driverphonenumber: driverphonenumber)));
              } else if (appstatus == "7") {
                print("Status 7 Status:--");
                total = double.parse(item.price.toString());
                finaltotal = double.parse(item.finalPrice.toString());
                coupontotal = double.parse(item.couponAmount.toString());
                additionaltotal = double.parse(item.addiTimePrice.toString());
                platformfee = double.parse(item.platformFee.toString());
                additionaltime = double.parse(item.addiTime.toString());
                whthercharge = double.parse(item.weatherPrice.toString());
                driver_id = item.dId.toString();
                request_id = item.id.toString();
                driverimage = "${item.profileImage.toString()}";
                String bookingType =
                    ctrl.allRequestDataModelupcoming?.bookingType ?? "taxi";
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => RideCompletePaymentScreen(
                              requestId: item.id.toString(),
                              bookingType: bookingType,
                            )));
              } else {
                print("ELSE");
              }
            });
          },
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  COMPLETED TAB
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildCompletedTab(AllRequestDataApiController ctrl) {
    final list = ctrl.allRequestDataModelcompleted?.reuqestList ?? [];

    if (list.isEmpty) {
      return _emptyState(
        title: 'No Completed Rides',
        subtitle: 'Once your rides are completed,\nthey will show up here.',
        icon: Icons.check_circle_outline_rounded,
        color: _kGreen,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        String paymentLabel = (item.walletPrice ?? 0) == 0
            ? (item.pName ?? '')
            : (item.paidAmount ?? 0) == 0
                ? 'Wallet'
                : 'Wallet + ${item.pName ?? ''}';

        return _rideCard(
          vehicleImage: item.vehicleImage,
          vehicleName: item.vehicleName,
          startTime: item.startTime,
          pickupTitle: item.pickup?.title,
          dropTitle: item.drop?.title,
          pickupSubtitle: item.pickup?.subtitle,
          dropSubtitle: item.drop?.subtitle,
          totalPrice: item.finalPrice?.toString(),
          paymentName: paymentLabel,
          statusBadge: _badge(
              color: _kGreen,
              label: 'Completed'.tr,
              icon: Icons.check_circle_outline_rounded),
          actionRow: _viewDetails(),
          onTap: () {
            driver_id = item.dId.toString();
            ridecompleterequestid = item.id.toString();
            driverimage = "${item.profileImage.toString()}";
            Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MyRideDetailScreen(
                      request_id: "${item.id}", status: "complete"),
                ));
          },
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  CANCELLED TAB
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildCancelledTab(AllRequestDataApiController ctrl) {
    final list = ctrl.allRequestDataModelcancelled?.reuqestList ?? [];

    if (list.isEmpty) {
      return _emptyState(
        title: 'No Cancelled Rides',
        subtitle:
            "You don't have any cancelled rides.\nAll your cancelled rides will be shown here.",
        icon: Icons.cancel_outlined,
        color: _kRed,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        String paymentLabel = (item.walletPrice ?? 0) == 0
            ? (item.pName ?? '')
            : (item.paidAmount ?? 0) == 0
                ? 'Wallet'
                : 'Wallet + ${item.pName ?? ''}';

        final vehicleImageSrc =
            (ctrl.allRequestDataModelcompleted?.reuqestList?.length ?? 0) >
                    index
                ? ctrl.allRequestDataModelcompleted!.reuqestList![index]
                    .vehicleImage
                : item.vehicleImage;

        return _rideCard(
          vehicleImage: vehicleImageSrc,
          vehicleName: item.vehicleName,
          startTime: item.startTime,
          pickupTitle: item.pickup?.title,
          pickupSubtitle: item.pickup?.subtitle,
          dropSubtitle: item.drop?.subtitle,
          dropTitle: item.drop?.title,
          totalPrice: item.finalPrice?.toString(),
          paymentName: paymentLabel,
          statusBadge: _badge(
              color: _kRed, label: 'Cancelled'.tr, icon: Icons.cancel_outlined),
          actionRow: _viewDetails(),
          onTap: () {
            print("***:-- ${item.id}");
            Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MyRideDetailScreen(
                      request_id: "${item.id}", status: "cancel"),
                ));
          },
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  SHIMMER
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildShimmerLoading() {
    final base = notifier.isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final highlight = notifier.isDark ? Colors.grey[700]! : Colors.grey[100]!;

    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Tab bar skeleton
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          // Cards skeleton
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemBuilder: (_, __) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12))),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                      height: 13,
                                      width: 100,
                                      color: Colors.white),
                                  const SizedBox(height: 5),
                                  Container(
                                      height: 10,
                                      width: 70,
                                      color: Colors.white),
                                ]),
                          ),
                          Container(
                              height: 24,
                              width: 72,
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(height: 1, color: Colors.white),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(children: [
                            Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle)),
                            Container(
                                width: 1.5, height: 30, color: Colors.white),
                            Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle)),
                          ]),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Container(height: 12, color: Colors.white),
                                const SizedBox(height: 20),
                                Container(
                                    height: 12,
                                    width: 150,
                                    color: Colors.white),
                              ])),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                                height: 13, width: 90, color: Colors.white),
                            Container(
                                height: 13, width: 80, color: Colors.white),
                          ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
