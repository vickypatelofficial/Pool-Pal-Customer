import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:poolpal/api_code/all_request_data_api_controller.dart';
import 'package:poolpal/api_code/vihical_ride_complete_order_api_controller.dart';
import 'package:poolpal/app_screen/driver_startride_screen.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/app_screen/my_ride_detail_screen.dart';
import 'package:poolpal/app_screen/dosti/dosti_history_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/app_screen/ride_complete_payment_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_flow_screen.dart';
import 'package:poolpal/timer_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

// Brand constants (matching my_ride_screen.dart)
const Color _kPrimary = Color(0xFFE7C334);
const Color _kGreen = Color(0xFF16A34A);
const Color _kBlue = Color(0xFF2563EB);
const Color _kRed = Color(0xFFDC2626);
const Color _kAmber = Color(0xFFF59E0B);
const Color _kDarkSurface = Color(0xFF252527);
const Color _kDarkBg = Color(0xFF1A1A1C);

class MyRidesNewScreen extends StatefulWidget {
  const MyRidesNewScreen({super.key});

  @override
  State<MyRidesNewScreen> createState() => _MyRidesNewScreenState();
}

class _MyRidesNewScreenState extends State<MyRidesNewScreen>
    with TickerProviderStateMixin {
  late final TabController _serviceTabController;

  ColorNotifier notifier = ColorNotifier();

  final List<Map<String, dynamic>> services = [
    {
      "title": "Taxi Booking",
      "icon": Icons.local_taxi_rounded,
      "color": Color(0xffE7C334),
      "available": true,
    },
    {
      "title": "Goods & Transport",
      "icon": Icons.local_shipping_rounded,
      "color": Color(0xff0088FF),
      "available": false,
    },
    {
      "title": "Poolpal Dosti",
      "icon": Icons.people_rounded,
      "color": Color(0xffE7C334),
      "available": true,
      "isDosti": true,
    },
    {
      "title": "Bus Ticket Booking",
      "icon": Icons.directions_bus_rounded,
      "color": Color(0xffEA2635),
      "available": false,
    },
    {
      "title": "Pool Yatra",
      "icon": Icons.alt_route_rounded,
      "color": Color(0xff1B8F38),
      "available": false,
    },
    {
      "title": "Hotel Booking",
      "icon": Icons.hotel_rounded,
      "color": Color(0xff5D4283),
      "available": false,
    },
  ];

  // Taxi ride tab state
  late final TabController _taxiTabController;
  dynamic userid;
  dynamic currencyy;
  bool _loading = true;
  // Track which taxi sub-tabs have been loaded (0=InProgress, 1=Completed, 2=Cancelled)
  final Set<int> _tabLoaded = {};
  final List<bool> _tabLoading = [false, false, false];
  AllRequestDataApiController allRequestDataApiController =
      Get.put(AllRequestDataApiController());

  @override
  void initState() {
    super.initState();
    _serviceTabController = TabController(length: services.length, vsync: this)
      ..addListener(() => setState(() {}));
    _taxiTabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        setState(() {});
        _loadTab(_taxiTabController.index);
      });
    _loadData();
  }

  @override
  void dispose() {
    _serviceTabController.dispose();
    _taxiTabController.dispose();
    super.dispose();
  }

  // Load prefs and initial tab (InProgress) only
  Future<void> _loadData() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final uid = prefs.getString("userLogin");
      final currency = prefs.getString("currenci");
      if (uid == null) return;
      final decoded = jsonDecode(uid);
      userid = decoded['id'];
      currencyy = currency != null ? jsonDecode(currency) : '₹';

      await _callApi(tabIndex: 0, status: "upcoming");
      _tabLoaded.add(0);
    } catch (e) {
      debugPrint("Error loading rides: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Called when user taps a taxi sub-tab
  Future<void> _loadTab(int tabIndex) async {
    if (_tabLoaded.contains(tabIndex) || userid == null) return;
    if (_tabLoading[tabIndex]) return;
    setState(() => _tabLoading[tabIndex] = true);
    final status = tabIndex == 0
        ? "upcoming"
        : tabIndex == 1
            ? "completed"
            : "cancelled";
    try {
      await _callApi(tabIndex: tabIndex, status: status);
      _tabLoaded.add(tabIndex);
    } catch (e) {
      debugPrint("Error loading tab $tabIndex: $e");
    } finally {
      if (mounted) setState(() => _tabLoading[tabIndex] = false);
    }
  }

  Future<void> _callApi({required int tabIndex, required String status}) async {
    await allRequestDataApiController.allrequestApi(
        uid: userid.toString(), status: status);
  }

  TextStyle _ts(double size, FontWeight weight, Color color,
          {double spacing = -0.2, double height = 1.3}) =>
      GoogleFonts.roboto(
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: spacing,
          height: height);

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    final bg = notifier.isDark ? _kDarkBg : Colors.white;
    final textPrimary =
        notifier.isDark ? Colors.white : const Color(0xFF111827);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        surfaceTintColor: bg,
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
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            color: textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 20.sp,
          ),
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
      body: Column(
        children: [
          // ── Horizontally scrollable service tab bar ──────────────────────
          const SizedBox(height: 16),
          SizedBox(
            height: 72,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 3 tabs visible at a time; 16px padding each side, 10px gap between
                final tabWidth = (constraints.maxWidth - 32 - 20) / 3;
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: services.length,
                  itemBuilder: (context, index) {
                    final svc = services[index];
                    final selected = _serviceTabController.index == index;
                    final color = svc['color'] as Color;
                    return GestureDetector(
                      onTap: () {
                        _serviceTabController.animateTo(index);
                        setState(() {});
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        width: tabWidth,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? color
                              : (notifier.isDark
                                  ? const Color(0xFF2C2C2E)
                                  : color.withValues(alpha: 0.08)),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? color
                                : color.withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              svc['icon'] as IconData,
                              size: 22,
                              color: selected ? Colors.white : color,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              svc['title'] as String,
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? Colors.white
                                    : (notifier.isDark
                                        ? Colors.grey.shade300
                                        : Colors.grey.shade700),
                              ),
                              textAlign: TextAlign.center,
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
          const SizedBox(height: 12),

          // ── Content below ────────────────────────────────────────────────
          Expanded(
            child: IndexedStack(
              index: _serviceTabController.index,
              children: services.map((svc) {
                if (svc['isDosti'] == true) {
                  return DostiHistoryScreen(isDark: notifier.isDark);
                }
                if (svc['available'] == true) {
                  return _buildTaxiContent();
                }
                return _buildComingSoon(svc);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── Taxi booking content (in-progress / completed / cancelled) ────────────
  Widget _buildTaxiContent() {
    const tabColors = [_kBlue, _kGreen, _kRed];
    final tabLabels = ['InProgress'.tr, 'Completed'.tr, 'Cancelled'.tr];
    final idx = _taxiTabController.index;

    return GetBuilder<AllRequestDataApiController>(
      builder: (ctrl) {
        if (_loading) return _buildShimmer();

        return Column(
          children: [
            // Sub tab selector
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
                        onTap: () {
                          _taxiTabController.animateTo(i);
                          setState(() {});
                        },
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
            const SizedBox(height: 12),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _taxiTabController,
                children: [
                  _tabLoading[0] ? _buildShimmer() : _buildInProgressTab(ctrl),
                  _tabLoading[1] ? _buildShimmer() : _buildCompletedTab(ctrl),
                  _tabLoading[2] ? _buildShimmer() : _buildCancelledTab(ctrl),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Coming soon ────────────────────────────────────────────────────────────
  Widget _buildComingSoon(Map<String, dynamic> svc) {
    final color = svc['color'] as Color;
    final textPrimary =
        notifier.isDark ? Colors.white : const Color(0xFF111827);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(svc['icon'] as IconData, size: 36, color: color),
          ),
          const SizedBox(height: 20),
          Text(
            svc['title'],
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Coming soon'.tr,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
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
            child: CircularProgressIndicator(strokeWidth: 1.5, color: _kAmber),
          ),
          const SizedBox(width: 5),
          Text('Pay Online',
              style: _ts(11, FontWeight.w600, _kAmber, spacing: -0.1)),
        ],
      ),
    );
  }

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
            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _kPrimary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Image.network(
                      vehicleImage ?? '',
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
                        Text(vehicleName ?? '',
                            style: _ts(16, FontWeight.w700, textPrimary,
                                spacing: -0.5)),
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
            // Route
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: _kPrimary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.trip_origin,
                            color: _kPrimary, size: 16),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pickup'.tr,
                                style: _ts(
                                    11,
                                    FontWeight.w600,
                                    isDark
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade600,
                                    spacing: 0)),
                            const SizedBox(height: 3),
                            Text(pickupTitle ?? '',
                                style: _ts(14, FontWeight.w600, textPrimary,
                                    spacing: -0.3),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 15),
                    child: Container(
                        width: 2,
                        height: 20,
                        color: _kPrimary.withValues(alpha: 0.30)),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: _kPrimary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.location_on,
                            color: _kPrimary, size: 16),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Drop-off'.tr,
                                style: _ts(
                                    11,
                                    FontWeight.w600,
                                    isDark
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade600,
                                    spacing: 0)),
                            const SizedBox(height: 3),
                            Text(dropTitle ?? '',
                                style: _ts(14, FontWeight.w600, textPrimary,
                                    spacing: -0.3),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Footer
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

  // ─── In-Progress tab ───────────────────────────────────────────────────────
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
          totalPrice: item.finalPrice?.toString(),
          paymentName: item.pName,
          statusBadge: showPaymentWaiting
              ? _paymentWaitingBadge()
              : _badge(
                  color: _statusColor(statusStr),
                  label: _statusLabel(statusStr),
                  icon: Icons.radio_button_checked_rounded),
          actionRow: showPaymentWaiting
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Pay Now'.tr,
                      style: _ts(13, FontWeight.w600, _kAmber, spacing: -0.2)),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      color: _kAmber, size: 11),
                ])
              : isStatus7
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('Pay Cash'.tr,
                          style:
                              _ts(13, FontWeight.w600, _kGreen, spacing: -0.2)),
                      const SizedBox(width: 3),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          color: _kGreen, size: 11),
                    ])
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('Open'.tr,
                          style: _ts(13, FontWeight.w600, _kPrimary,
                              spacing: -0.2)),
                      const SizedBox(width: 3),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          color: _kPrimary, size: 11),
                    ]),
          onTap: () {
            final appstatus = item.status?.toString() ?? '';
            driver_id = item.dId.toString();
            vihicalname = item.vehicleName ?? '';
            vihicalimage = item.vehicleImage ?? '';
            picktitle = item.pickup?.title ?? '';
            picksubtitle = item.pickup?.subtitle ?? '';
            droptitle = item.drop?.title ?? '';
            dropsubtitle = item.drop?.subtitle ?? '';
            vihicalrice = double.tryParse(item.price?.toString() ?? '0') ?? 0;
            tot_hour = item.runTime?.hour?.toString() ?? '0';
            tot_time = item.runTime?.minute?.toString() ?? '0';
            tot_secound = item.runTime?.second?.toString() ?? '0';
            request_id = item.id?.toString() ?? '';
            droptitlelist
              ..clear()
              ..addAll((item.dropList ?? [])
                  .map((d) => {"title": d['title'], "subt": d['subtitle']}));

            if (appstatus == '7') {
              final bookingType =
                  ctrl.allRequestDataModelupcoming?.bookingType ?? 'taxi';
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => RideCompletePaymentScreen(
                          requestId: item.id.toString(),
                          bookingType: bookingType)));
            } else if (appstatus == '5' || appstatus == '6') {
              timervarable = appstatus == '5';
              livelat = double.tryParse(item.latitude?.toString() ?? '0') ?? 0;
              livelong =
                  double.tryParse(item.longitude?.toString() ?? '0') ?? 0;
              imagenetwork = item.mapImg ?? '';
              droppointstartscreen.add(PointLatLng(
                double.tryParse(item.drop?.latitude ?? '0') ?? 0,
                double.tryParse(item.drop?.longitude ?? '0') ?? 0,
              ));
              drivername = '${item.firstName} ${item.lastName}';
              drivervihicalnumber = item.vehicleNumber ?? '';
              driverimage = item.profileImage ?? '';
              driverrating = item.avgStar?.toString() ?? '0';
              driverlanguage = item.language ?? '';
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => DriverStartrideScreen(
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
            } else {
              extratime = ctrl.allRequestDataModelupcoming?.driverWaitTime
                      ?.toString() ??
                  '0';
              if (appstatus == '3') otpstatus = true;
              Get.find<GlobalDriverAcceptClass>().driverdetailfunction(
                lat: double.tryParse(item.pickup?.latitude ?? '0') ?? 0,
                long: double.tryParse(item.pickup?.longitude ?? '0') ?? 0,
                d_id: item.dId.toString(),
                request_id: item.id.toString(),
                context: context,
              );
            }
          },
        );
      },
    );
  }

  // ─── Completed tab ─────────────────────────────────────────────────────────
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
        final paymentLabel = (item.walletPrice ?? 0) == 0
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
            driverimage = item.profileImage ?? '';
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => MyRideDetailScreen(
                        request_id: item.id.toString(), status: 'complete')));
          },
        );
      },
    );
  }

  // ─── Cancelled tab ─────────────────────────────────────────────────────────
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
        final paymentLabel = (item.walletPrice ?? 0) == 0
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
          totalPrice: item.finalPrice?.toString(),
          paymentName: paymentLabel,
          statusBadge: _badge(
              color: _kRed, label: 'Cancelled'.tr, icon: Icons.cancel_outlined),
          actionRow: _viewDetails(),
          onTap: () {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => MyRideDetailScreen(
                        request_id: item.id.toString(), status: 'cancel')));
          },
        );
      },
    );
  }

  // ─── Shimmer ───────────────────────────────────────────────────────────────
  Widget _buildShimmer() {
    final base = notifier.isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final highlight = notifier.isDark ? Colors.grey[700]! : Colors.grey[100]!;
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: 4,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemBuilder: (_, __) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                height: 130,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
